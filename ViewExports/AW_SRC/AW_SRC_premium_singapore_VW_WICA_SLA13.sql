
CREATE VIEW premium_singapore.VW_WICA_SLA13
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
		i.recseq,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest
FROM	AW_SRC.premium_singapore.ihm042 AS i
WHERE	i.dwldat IS NOT NULL
)
SELECT  i.dwldat AS [Technical Start Date],
224-DATEDIFF(dd,i.dwldat,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
224 AS [MOM SLA Target],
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
irs.entdat AS [MOM Claims Status Entry Date]
FROM   AW_SRC.premium_singapore.ihm041 AS i 
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = i.claim
	    LEFT JOIN latest_claim_status_mom AS irs ON irs.claim= i.claim
		LEFT JOIN AW_SRC.premium_singapore.clm100 c ON c.claim = i.claim 
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = irs.stat	
WHERE	 --Then, the above claims should not appear on the SLA
     irs.asttyp ='FATAL'
      AND irs.stat NOT IN ('2010'--Settled OR --
					,'2005'--Withdrawn OR
					,'2011'--No Further Action or
					,'2006'--Suspended or
					,'2007'--Notice of Computation Issued - Rejected or
					,'2008'--Notice of Computation Issued
					)
	
		AND irs.is_latest =1--latest status
		AND ps.clstat IN ('O','R')--not closed

