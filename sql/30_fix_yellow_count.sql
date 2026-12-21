-- =====================================================================
--  30_fix_yellow_count.sql   (run as FOOTREF - once, before the demo)
--  UCL Referee & Discipline Analytics - INSY 8311
--  Sharangabo Marvin Joseph
--
--  Fix found while preparing the demo: trg_card_discipline counted ALL
--  of a player's yellow cards of the season, also those from LATER
--  matches. Loading matches in date order hid this, but a reload in the
--  demo (pkg_load.run_load) re-enters Matchdays 1-5 while Matchday 6 is
--  already in, so a ban could be counted at the wrong match.
--  Now only yellows up to and including this match count.
--  The only change from script 18 is the line marked "NEW".
-- =====================================================================

CREATE OR REPLACE TRIGGER trg_card_discipline
FOR INSERT ON referee_card_log
COMPOUND TRIGGER

    TYPE t_ids IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    g_cards  t_ids;
    g_n      PLS_INTEGER := 0;

    -- one suspension + one HIGH alert
    PROCEDURE add_suspension (p_card referee_card_log%ROWTYPE, p_season NUMBER,
                              p_date DATE, p_reason VARCHAR2, p_text VARCHAR2) IS
    BEGIN
        INSERT INTO player_suspensions
            (player_id, club_id, season_id, reason, source_match_id, source_match_date)
        VALUES (p_card.player_id, p_card.club_id, p_season, p_reason, p_card.match_id, p_date);

        INSERT INTO alerts (alert_type, severity, match_id, player_id, club_id, referee_id, message)
        VALUES ('SUSPENSION', 'HIGH', p_card.match_id, p_card.player_id, p_card.club_id,
                p_card.referee_id, p_text || ': suspended for the next match');
    END;

    AFTER EACH ROW IS
    BEGIN
        IF NOT pkg_security.is_etl AND :NEW.player_id IS NOT NULL THEN
            g_n := g_n + 1;
            g_cards(g_n) := :NEW.card_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_card     referee_card_log%ROWTYPE;
        v_season   NUMBER;
        v_date     DATE;
        v_name     players.full_name%TYPE;
        v_yellows  NUMBER;
    BEGIN
        FOR i IN 1 .. g_n LOOP
            SELECT * INTO v_card FROM referee_card_log WHERE card_id = g_cards(i);
            SELECT season_id, match_date INTO v_season, v_date
            FROM   matches WHERE match_id = v_card.match_id;
            SELECT full_name INTO v_name FROM players WHERE player_id = v_card.player_id;

            IF v_card.card_type IN ('RED', 'SECOND_YELLOW') THEN
                add_suspension(v_card, v_season, v_date, 'RED_CARD', v_name || ' sent off');
            ELSE
                -- yellows this season up to this match (not from a match with a second yellow)
                SELECT COUNT(*) INTO v_yellows
                FROM   referee_card_log l
                JOIN   matches m ON m.match_id = l.match_id
                WHERE  l.player_id = v_card.player_id
                AND    m.season_id = v_season
                AND    m.match_date <= v_date                       -- NEW: not later matches
                AND    l.card_type = 'YELLOW'
                AND    NOT EXISTS (SELECT 1 FROM referee_card_log x
                                   WHERE  x.match_id  = l.match_id
                                   AND    x.player_id = l.player_id
                                   AND    x.card_type = 'SECOND_YELLOW');

                IF v_yellows >= 3 AND MOD(v_yellows, 2) = 1 THEN
                    add_suspension(v_card, v_season, v_date, 'YELLOW_ACCUMULATION',
                                   v_name || ' reached ' || v_yellows || ' yellow cards');
                ELSIF v_yellows >= 2 THEN
                    INSERT INTO alerts (alert_type, severity, match_id, player_id, club_id, message)
                    VALUES ('SUSPENSION_RISK', 'WARN', v_card.match_id, v_card.player_id,
                            v_card.club_id, v_name || ' has ' || v_yellows
                            || ' yellow cards: one more means a suspension');
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;

END trg_card_discipline;
/

SELECT trigger_name, status FROM user_triggers WHERE trigger_name = 'TRG_CARD_DISCIPLINE';
