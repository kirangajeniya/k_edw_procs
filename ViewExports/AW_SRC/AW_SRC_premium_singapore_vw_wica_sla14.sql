
CREATE   VIEW premium_singapore.vw_wica_sla14
AS
-- =============================================
-- Description:	sla #14, Any withdrawal of claims
-- Criteria: Claims Withdrawn and not notified to MOM yet. Once notified/submitted to MOM, the Claims should be dropped out of SLA report.
-- =============================================
WITH	latest_mom_claim_status
AS 
(
SELECT	i.momclm ,
		i.mompol,
		i.claim,
		s.itmdes AS wica_status,
		i.asttyp,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		CASE WHEN i.stat ='2005' THEN Row_number() OVER	(PARTITION BY i.claim,i.mompol,i.stat ORDER BY i.recseq DESC) ELSE NULL  END AS is_latest_wd,
		ISNULL(tmedloc,0.0)tmedloc,
		ISNULL(mcwloc,0.0) mcwloc,
		i.entdat AS status_date,
		i.wddat,
		i.subdat AS [SubmittedtoMOMDate],
		recseq
FROM	AW_SRC.premium_singapore.ihm042 AS i
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = i.stat
WHERE	i.dwldat IS NOT NULL --represents status in draft mode
)	

SELECT 
		irs.wddat AS [Technical Start Date],
		7 - DATEDIFF(dd,irs.wddat,GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		7 AS [MOM SLA Target],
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
		lt.wica_status  AS [WICA Status],
		lt.asttyp AS [Assessment Type ],
		irs.status_date AS [MOM Claim Status Date],
		irs.SubmittedtoMOMDate
FROM	AW_SRC.premium_singapore.ihm041 AS i
		LEFT JOIN latest_mom_claim_status AS irs			ON irs.claim= i.claim 
		LEFT JOIN AW_SRC.premium_singapore.clm100 AS c 		ON i.claim = c.claim 
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps	ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h	ON c.nxtid = h.premium_user_id
		LEFT JOIN latest_mom_claim_status lt ON lt.claim = c.claim AND lt.is_latest = 1
WHERE	irs.wica_status ='WITHDRAWN'
		AND irs.is_latest_wd =1		--latest status
		AND ps.clstat IN ('O','R')
		AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.ihm047 AS i2 WHERE i2.recseq = irs.recseq AND COALESCE(i2.docsntdt3,i2.docsntdt2,i2.docsntdt1) IS NOT NULL)

