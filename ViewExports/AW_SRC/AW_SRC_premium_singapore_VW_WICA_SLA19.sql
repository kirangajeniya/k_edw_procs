
CREATE VIEW premium_singapore.VW_WICA_SLA19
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
		i.perincap,
		ISNULL(tmedloc,0.0)tmedloc,
		ISNULL(mcwloc,0.0) mcwloc,
		i.ofadat,
		i.recseq,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		CASE WHEN i.stat ='2009' THEN Row_number() OVER	(PARTITION BY i.claim,i.mompol,i.stat ORDER BY i.recseq DESC) ELSE NULL  END AS is_latestObj
	FROM	AW_SRC.premium_singapore.ihm042 AS i
WHERE	i.dwldat IS NOT NULL
)
SELECT IIF(irs.stat='2009',i7.notrecdt,irs.ofadat) AS [Technical Start Date],
IIF(irs.stat='2009',7,15)+IIF((irs.stat = '2008'  AND irs.perincap > 0.0),7,0)-DATEDIFF(dd,IIF(irs.stat='2009',i7.notrecdt,irs.ofadat),GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
IIF(irs.stat='2009',7,15)+IIF((irs.stat = '2008'  AND irs.perincap > 0.0),7,0) AS [MOM SLA Target],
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
WHERE	irs.stat IN ('2007','2008','2009' ) -- NOC Issued or NOC Issued-Rejected  or Objection
		AND ps.clstat IN ('O','R')--not closed
		AND 
		   CASE 
		        WHEN irs.is_latest =1 AND (irs.stat = '2008' AND	((irs.tmedloc = 0.0  AND  irs.mcwloc = 0.0)AND irs.perincap <> 0.0)
									    OR  (irs.perincap = 0.0  AND  DATEDIFF(dd,irs.ofadat,GETDATE())	< 15))  THEN 1  ---Drop off When NOC Issued and there is AP payment made & 
				                                                                                                    --Drop off When NOC Issued is 0% then Claims Status Entry Date  + 14 days is over
				WHEN irs.is_latest = 1 AND (irs.stat = '2007' AND  DATEDIFF(dd,irs.ofadat,GETDATE())	< 15) THEN  1 --Drop off  When NOC Issued - Rejected and then Claims Status Entry Date  + 14 days is over
				WHEN lt.stat NOT IN ('2007','2008') AND  (irs.is_latestObj =1 AND irs.stat = '2009' AND  NOT EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.ihm047 AS i7 WHERE i7.recseq = irs.recseq AND COALESCE(i7.docsntdt3,i7.docsntdt2,i7.docsntdt1) IS NOT NULL)) THEN 1
				ELSE 0 
				END =1 

			; --Drop off 

