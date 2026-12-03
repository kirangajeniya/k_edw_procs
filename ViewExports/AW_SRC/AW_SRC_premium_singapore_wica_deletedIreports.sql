
CREATE VIEW premium_singapore.wica_deletedIreports
AS
WITH dupIreport AS (
				SELECT  i.claim,i.momclm,i.recseq,ROW_NUMBER() OVER(PARTITION BY i.claim ORDER BY i.recseq  ASC) AS rn
				FROM AW_SRC.premium_singapore.ihm042 AS i
				WHERE i.dwldat IS NOT NULL 
				AND i.claim IN (
								SELECT i.claim
								FROM AW_SRC.premium_singapore.ihm042 AS i
								WHERE i.dwldat IS NOT NULL 
								GROUP BY i.claim
								HAVING COUNT(DISTINCT i.momclm) > 1
				)
)

		-- Dupes
		SELECT d.claim, d.momclm 
		FROM dupIreport d 
		WHERE d.rn = 1
		
UNION

		-- Removed iReports on Cleanup List (flag ihm041.stat = 'D')	SD-180363
		SELECT cl.claim, cl.irref AS momclm
		FROM AW_SRC.premium_singapore.ihm041		cl
		WHERE cl.stat = 'D'
		
;

