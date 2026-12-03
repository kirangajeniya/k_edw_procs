
CREATE VIEW premium_singapore.VW_WICA_SLA15
AS
SELECT i.dwldat AS [Technical Start Date],
30-DATEDIFF(dd,i.dwldat,GETDATE()) [Days remaining],
'' [SLA Completion Date],
30 AS [MOM SLA Target],
c.policy AS [Policy no.],
ISNULL(i.ername,c.name1) AS [Insured's name],
i.clname AS[Claimant's Name],
i.dwldat [Date iReport Routed],
i.momclm AS [IR Ref No.],
i.irref AS [MOM Claim Ref No.],
c.claim AS [Our Claim no.],
TRY_CONVERT(VARCHAR,CASE WHEN LEN(doa) < 10 THEN TRY_CONVERT(DATE,doa,3)
							ELSE TRY_CONVERT(DATE,doa,103)
							END,120) AS [Date of Loss (As per iReport)],
c.losdat AS [Date of Loss (As per Premium System)],
ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
ps.clstat AS[Claims Status],
t.itmdes AS [WICA Status],
t.asttyp AS [Assessment Type],
i4.doacort AS [DOA iReport correct?],
COALESCE(t.docsntdt1,t.docsntdt2,t.docsntdt3) AS [Date Documents Sent Through e-services]
FROM	AW_SRC.premium_singapore.clm100 AS c 
		INNER JOIN AW_SRC.premium_singapore.ihm041 AS i ON i.claim = c.claim 
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON c.claim = i4.claim 
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN (SELECT  i2.claim,i2.momclm,i2.mompol,ROW_NUMBER() OVER (Partition BY i2.claim ORDER BY i2.recseq DESC) AS rn,i7.docsntdt1,i7.docsntdt2,i7.docsntdt3,s.itmdes,i2.asttyp
				   FROM AW_SRC.premium_singapore.ihm042 AS i2 
				   LEFT JOIN AW_SRC.premium_singapore.ihm047 AS i7 ON i2.recseq = i7.recseq
				   LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = i2.stat
				   WHERE i2.dwldat IS NOT NULL
                	) t ON c.claim = t.claim AND t.rn =1
WHERE	(   (
		i4.momclm IS NULL--No ireport Tagged
        AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'083') ='2021' --WICA 2021 stat code
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'085') = 'NO' --Policy extension Stat Code - No
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'042') = 'NO' --TTFW stat code - No
		AND EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'084') ='NO' --Non-Reportable injuries Stat Code - No 
		)
		OR 
		( i4.doacort = 'False')--DOA iReport correct? ï¿½ No
		)
		AND ps.clstat IN ('O','R');


