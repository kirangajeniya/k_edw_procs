
CREATE   VIEW premium_singapore.vw_wica_sla16
AS
-- =============================================
-- Description:	sla #16, 2nd Claim Status Update to MOM for "pending investigation" claims
-- Criteria: Claims pending investigation or
-- =============================================
WITH	latest_claim_status_mom
AS
(
SELECT	i.momclm ,
		i.mompol,
		i.claim,
		s.itmdes AS wica_status,
		i.asttyp AS assesment_type,
		i.finame AS ame,
		i.admin AS primafacie_admisabiity,
		i.inadminrsn AS primafacie_inadmisability_reason,
		RANK() OVER	(PARTITION BY i.claim,i.mompol ORDER BY i.recseq DESC) AS is_latest,
		i.finame,
		i.admin,
		inadminrsn,
		ISNULL(tmedloc,0.0)tmedloc,
		ISNULL(mcwloc,0.0) mcwloc,
		i.entdat AS status_date,
		CASE WHEN i.asttyp = 'PI' THEN 56 ELSE 112 END AS sla_window
FROM	AW_SRC.premium_singapore.ihm042 AS i
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s		ON s.tabcod = 'U516' AND s.itmcod = i.stat
WHERE	i.dwldat IS NOT NULL --represents the status in draft
)


SELECT
		i.dwldat AS [Technical Start Date],
		irs.sla_window-DATEDIFF(dd,i.dwldat,GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		irs.sla_window AS [MOM SLA Target],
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
		irs.wica_status  AS [WICA Status],
		irs.assesment_type AS [Assessment Type ],
		irs.status_date AS [MOM Claim Status Date]
FROM	AW_SRC.premium_singapore.ihm041 AS i
		LEFT JOIN AW_SRC.premium_singapore.clm100 AS c		ON i.claim = c.claim
		LEFT JOIN latest_claim_status_mom AS irs			ON irs.claim= c.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps	ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h	ON c.nxtid = h.premium_user_id
WHERE
		irs.wica_status ='PENDING INVESTIGATION'
		AND irs.assesment_type IN ('FATAL','OD-PI','PI')
		AND irs.is_latest =1 --latest status
		AND ps.clstat IN ('O','R') --not closed

