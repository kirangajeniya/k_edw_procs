
CREATE VIEW premium_singapore.VW_WICA_SLA18
AS
WITH	latest_claim_status_mom
AS
(
SELECT	i.momclm ,
		i.mompol,
		i.claim,
		i.stat,
		i.asttyp,
		i.entdat,
		recseq,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		CASE WHEN i.stat IN ('2002','2004') THEN Row_number() OVER	(PARTITION BY i.claim,i.mompol,IIF(i.stat IN ('2002','2004'),1,0) ORDER BY i.recseq DESC) ELSE NULL  END AS is_latestPI	
FROM	AW_SRC.premium_singapore.ihm042 AS i
WHERE	i.dwldat IS NOT NULL
)
SELECT i.dwldat AS [Technical Start Date],
CASE WHEN i.clidtycd = 'N' THEN 28 ELSE 83 END -DATEDIFF(dd,i.dwldat,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
CASE WHEN i.clidtycd = 'N' THEN 28 ELSE 83 END AS [MOM SLA Target],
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
lt.asttyp AS [Assessment Type ],
CASE WHEN i.clidtycd = 'N' THEN 'Local' ELSE 'Foreigner' END AS [Local/Foreigner],
COALESCE(i4.midocsntdt3,i4.midocsntdt2,i4.midocsntdt1) AS [Date Documents Sent Through e-services]
FROM   AW_SRC.premium_singapore.ihm041 AS i
		INNER JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = i.claim
	    LEFT JOIN latest_claim_status_mom AS irs ON irs.claim= i.claim
		LEFT JOIN AW_SRC.premium_singapore.clm100 c ON c.claim = i.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN latest_claim_status_mom lt ON lt.claim = c.claim AND lt.is_latest = 1
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = lt.stat
WHERE	i4.mirprcvdt IS NOT NULL--"Date Medical Report Received to Certify Mental Incapacity"
AND  irs.stat IN ('2002','2004') --Pending Investigation or Admitted-Under Investigation
		AND irs.is_latestPI =1--latest status
		AND ps.clstat IN ('O','R')--not closed
		AND COALESCE(i4.midocsntdt3,i4.midocsntdt2,i4.midocsntdt1) IS  NULL; --Drop off  When Mental Incapacitated - Dates Document Sent Through E-services

