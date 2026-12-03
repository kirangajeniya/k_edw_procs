
CREATE VIEW premium_singapore.VW_WICA_SLA3
AS
SELECT  
c.notdat AS [Technical Start Date],
21-DATEDIFF(dd,c.notdat,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
21 AS [MOM SLA Target],
c.policy AS [Policy no.],
ISNULL(i.ername,c.name1) AS [Insured's name],
ISNULL(i.clname,cl.clname) AS [Claimant's Name],
c.claim AS [Our Claim no.],
c.losdat AS [Date of Loss (As per Premium System)],
ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
ps.clstat AS [Claims Status]
,c.notdat [Date of Nofication]
FROM	AW_SRC.premium_singapore.clm100 AS c
		LEFT JOIN AW_SRC.premium_singapore.ihm041 AS i ON i.claim = c.claim
		LEFT JOIN  AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = c.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN (SELECT *,ROW_NUMBER() OVER(PARTITION BY Cl.claim ORDER BY clmant)AS crn  FROM AW_SRC.premium_singapore.clm110 Cl) AS cl ON cl.claim = c.claim AND cl.crn = 1
WHERE	i4.claim IS NULL --No ireport Tagged
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'083') ='2021' --WICA 2021 stat code
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'085') = 'NO' --Policy extension Stat Code - No
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'042') = 'NO' --TTFW stat code - No
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'084') ='NO' --Non-Reportable injuries Stat Code - No
		AND ps.clstat IN ('O','R')
		AND NOT EXISTS (SELECT 1
		                    FROM AW_SRC.premium_singapore.ihm045 ihm045
	                        WHERE ihm045.outsysid = 'MOM'
						AND Ihm045.msgtyp   = 'NCWM'
						AND ihm045.inout    = 'OUT'
						AND ihm045.key1     = c.claim
						AND ihm045.msgSta   = 'C'
						)--Drop off criteria
						;

		;

