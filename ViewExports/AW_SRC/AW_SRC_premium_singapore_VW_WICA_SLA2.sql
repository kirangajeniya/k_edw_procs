
CREATE VIEW premium_singapore.VW_WICA_SLA2
AS
WITH sla_2
AS 
(

SELECT	
ir.dwldat AS [Technical Start Date],
28-DATEDIFF(dd,ir.dwldat,GETDATE()) [Days remaining],
'' [SLA Completion Date],
28 AS [MOM SLA Target],
c.policy AS [Policy no.],
ISNULL(ir.ername,c.name1) AS [Insured's name],
ir.clname AS[Claimant's Name],
ir.dwldat [Date iReport Routed],
ir.irref AS [IR Ref No.],
i.momclm AS [MOM Claim Ref No.],
c.claim AS [Our Claim no.],
c.losdat AS [Date of Loss (As per Premium System)],
ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
cs.clstat AS [Claims Status],
s.itmdes AS [WICA Status],
i.asttyp AS [Assessment Type],
COALESCE(i7.docsntdt1,i7.docsntdt2,i7.docsntdt3) AS [Date Documents Sent Through e-services],
i.admin AS [Prima Facie Admissibility],
RANK() OVER	(PARTITION BY i.momclm,i.mompol ORDER BY i.recseq DESC) AS is_latest
FROM	AW_SRC.premium_singapore.ihm042 AS i
		INNER JOIN AW_SRC.premium_singapore.ihm041 AS ir ON  ir.claim = i.claim
		LEFT JOIN AW_SRC.premium_singapore.ihm044 AS i4 ON i4.claim = i.claim 
		LEFT JOIN AW_SRC.premium_singapore.ihm047 AS i7 ON i7.recseq = i.recseq
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = i.stat
		LEFT JOIN AW_SRC.premium_singapore.clm100 AS c ON c.claim = i.claim   
		LEFT JOIN AW_SRC.premium_singapore.claim_status AS cs ON cs.claim = i.claim		
        LEFT JOIN DM_DataStandard.premium.LoginUserMap h  ON c.nxtid = h.premium_user_id  
WHERE i.dwldat IS NOT NULL
)		

SELECT * FROM sla_2 WHERE sla_2.is_latest =1 AND sla_2.[WICA Status] = 'PENDING INVESTIGATION' AND sla_2.[Claims Status] IN ('O','R');

