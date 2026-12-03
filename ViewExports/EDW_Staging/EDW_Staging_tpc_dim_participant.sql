

CREATE VIEW tpc.dim_participant
AS

SELECT part.participant_key
      ,part.participant_name
FROM	tpc.participant part
WHERE EXISTS (SELECT sub.participant_key FROM tpc.bad_debt_provision sub WHERE sub.participant_key = part.participant_key)
OR EXISTS (SELECT sub.participant_key FROM tpc.participant_credit_rating sub WHERE sub.participant_key = part.participant_key)



