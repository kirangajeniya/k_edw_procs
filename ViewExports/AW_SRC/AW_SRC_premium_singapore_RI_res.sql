
CREATE VIEW [premium_singapore].[RI_res] 

AS

----- View for Fac TTY-----

WITH RI_FAC_TTY 

as
(
SELECT claim , SUM(ri_per) AS Fac_TTY FROM 
(
SELECT claim , CASE WHEN csftq IN ('D' , 'F' , 'T') 
THEN SUM(risi_p)
ELSE 0 END  AS ri_per FROM premium_singapore.clm300
GROUP BY claim,
csftq
) k GROUP BY claim 

),

---- View for Quota share----
RI_QS
as
(
SELECT claim , SUM(ri_per) AS QS FROM 
(
SELECT claim , CASE WHEN csftq IN ('W') 
THEN SUM(risi_p)
ELSE 0 END  AS ri_per FROM premium_singapore.clm300
GROUP BY claim,
csftq
) k GROUP BY claim 
)

SELECT f.claim , 
       f.Fac_TTY AS Fac_TTY,
	   (100-f.Fac_TTY)*q.qs*0.01  AS Quota_Share,
	   f.Fac_TTY  + (100-f.Fac_TTY)*q.qs*0.01  AS ri_per

FROM RI_FAC_TTY f 
JOIN RI_QS q ON f.claim = q.claim 
