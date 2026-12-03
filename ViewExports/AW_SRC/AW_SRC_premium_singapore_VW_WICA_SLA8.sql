
CREATE VIEW premium_singapore.VW_WICA_SLA8
AS
WITH sla_8
AS
(

SELECT	i.momclm ,
		i.mompol,
		i.claim,
		i.stat,
		i.asttyp,
		i.finame AS ame,
		i.admin AS primafacie_admisabiity,
		i.inadminrsn AS primafacie_inadmisability_reason,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		i.finame,
		i.admin,
		inadminrsn,
		ISNULL(tmedloc,0.0)tmedloc,
		ISNULL(mcwloc,0.0) mcwloc,
		MIN(CASE WHEN i.stat IN ('2003','2004') THEN i.entdat END) OVER	(PARTITION BY i.claim,i.mompol) AS [StatusDate],
		MIN(CASE WHEN i.stat IN ('2003','2004') AND subdat IS NOT NULL  THEN i.entdat END) OVER (PARTITION BY i.claim ) AS Mom_informeddate
FROM	AW_SRC.premium_singapore.ihm042 AS i
WHERE i.dwldat IS NOT NULL
)
SELECT irs.StatusDate AS [Technical Start Date],
21-DATEDIFF(dd,irs.StatusDate,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
21 AS [MOM SLA Target],
c.policy AS [Policy no.],
ISNULL(i.ername,c.name1) AS [Insured's name],
i.clname AS [Claimant's Name],
i.dwldat AS [Date iReport Routed],
i.momclm AS [IR Ref No.],
i.irref AS [MOM Claim Ref No.],
c.claim AS [Our Claim no.],
c.losdat AS [Date of Loss (As per Premium System)],
ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
ps.clstat AS [Claims Status],
s.itmdes  AS [WICA Status],
irs.asttyp AS [Assessment Type ],
irs.Mom_informeddate AS [Date Informed MOM that claim is admitted]	,
d.dvdate AS [DV Recp Date],
irs.StatusDate AS  [Date of Nofication]
FROM	AW_SRC.premium_singapore.clm100 AS c
		LEFT JOIN AW_SRC.premium_singapore.ihm041 AS i ON i.claim = c.claim
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = c.claim
		LEFT JOIN sla_8 AS irs ON irs.claim= c.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = irs.stat
	    LEFT JOIN (SELECT claim,dvdate,ROW_NUMBER() OVER(PARTITION BY cp.claim ORDER BY cp.trndat desc) AS dvrn
		            FROM AW_SRC.premium_singapore.Clm130 cp
		            WHERE  ISNULL(cp.releas, 0)=1 AND cp.cpc_cd IN ('AT','AM')) d ON d.claim = c.claim AND d.dvrn =1
WHERE	EDW_Staging.[dbo].[get_premium_stat_value](c.styp20,c.sval20,'083') ='2021' --WICA before 2021
		AND  irs.stat IN ('2003','2004') -- ADMITTED - TEMPORARY INCAPACITY or ADMITTED - UNDER ASSESSMENT
		AND irs.is_latest =1
		AND (irs.tmedloc = 0.0  AND  mcwloc = 0.0) --Drop off: claims that have not be paid within 21 days
		AND ps.clstat IN ('O','R');

