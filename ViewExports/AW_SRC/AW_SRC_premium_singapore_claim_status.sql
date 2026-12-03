
CREATE VIEW premium_singapore.claim_status
/****************************
View to get Premium SG claim latest status
********************************************************/
AS
SELECT *
FROM
(
    SELECT c.claim,
           c.clstat,
           RANK() OVER (PARTITION BY c.claim ORDER BY c.entdat DESC, c.enttim DESC) AS is_latest
    FROM AW_SRC.premium_singapore.Clm102 c
) cs
WHERE cs.is_latest = 1;

