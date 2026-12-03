
CREATE VIEW premium_singapore.VW_WICA_SLA7
AS
WITH	latest_claim_status_mom
AS
(
SELECT	i.momclm ,
		i.mompol,
		i.claim,
		i.stat,
		i.asttyp,
		i.recseq,
		i.ofadat,
		MIN(CASE WHEN i.stat ='2007' THEN i.entdat END) OVER	(PARTITION BY i.claim,i.mompol) entdat,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		CASE WHEN i.stat ='2007' THEN Row_number() OVER	(PARTITION BY i.claim,i.mompol,i.stat ORDER BY i.recseq DESC) ELSE NULL  END AS rejected_rn
FROM	AW_SRC.premium_singapore.ihm042 AS i
WHERE	i.dwldat IS NOT NULL
)
SELECT irs.ofadat AS [Technical Start Date],
2-DATEDIFF(dd,irs.ofadat,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
2 AS [MOM SLA Target],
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
COALESCE(i7.docsntdt3,i7.docsntdt2,i7.docsntdt1) AS [Date Documents Sent Through e-services],
irs.entdat AS [MOM Claims Status Entry Date],
irs.ofadat AS [Issued Date for NOC]
FROM   AW_SRC.premium_singapore.ihm041 AS i
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = i.claim
	    LEFT JOIN latest_claim_status_mom AS irs ON irs.claim= i.claim
		LEFT JOIN AW_SRC.premium_singapore.clm100 c ON c.claim = i.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN latest_claim_status_mom lt ON lt.claim = c.claim AND lt.is_latest = 1
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = lt.stat
		LEFT JOIN AW_SRC.premium_singapore.ihm047 AS i7 ON i7.recseq = irs.recseq 
WHERE	irs.stat ='2007' --Notice Of Computated issued - Rejected Claim
		AND irs.rejected_rn =1--latest status
		AND ps.clstat IN ('O','R')--not closed
		AND COALESCE(i7.docsntdt3,i7.docsntdt2,i7.docsntdt1) IS  NULL; --Drop off  When Dates Document Sent Through E-Services - "Entry Date" of MOM Claim Status

