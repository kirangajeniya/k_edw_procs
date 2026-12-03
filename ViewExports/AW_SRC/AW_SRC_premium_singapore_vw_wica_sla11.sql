
CREATE   VIEW [premium_singapore].[vw_wica_sla11]
AS
-- =============================================
-- Description:	sla #11, Medical report for PI/OD/Medical Condition Claim
-- Medical report not received from hospital within 6 months from the date of accident
-- =============================================
WITH	latest_mom_claim_status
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
				--ISNULL(tmedloc,0.0)tmedloc,
				--ISNULL(mcwloc,0.0) mcwloc,
				i.entdat AS status_date
		FROM	AW_SRC.premium_singapore.ihm042 AS i
				LEFT JOIN AW_SRC.premium_singapore.sym100 AS s		ON s.tabcod = 'U516' AND s.itmcod = i.stat
		WHERE	i.dwldat IS NOT NULL --represents status in draft mode
)


SELECT
		c.losdat AS [Technical Start Date],
		168-DATEDIFF(dd,c.losdat,GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		168 AS [MOM SLA Target],
		c.policy AS [Policy no.],
		ISNULL(i.ername,c.name1) AS [Insured's name],
		i.clname AS [Claimant's Name],
		i.dwldat AS [Date iReport Routed],
		i.momclm AS [IR Ref No.],
		i.irref  AS [MOM Claim Ref No.],
		c.claim  AS [Our Claim no.],

		c.losdat AS [Date of Loss (As per Premium System)],
		ISNULL(h.premium_user_name,'Uncoded') AS [Claim Handler],
		ps.clstat AS [Claims Status],
		irs.wica_status  AS [WICA Status],
		irs.assesment_type AS [Assessment Type],
		irs.status_date AS [MOM Claim Status Date]
FROM	AW_SRC.premium_singapore.ihm041 AS i
		LEFT JOIN AW_SRC.premium_singapore.clm100 AS c		ON i.claim = c.claim
		LEFT JOIN latest_mom_claim_status AS irs			ON irs.claim= c.claim
		LEFT JOIN AW_SRC.premium_singapore.claim_status ps	ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h	ON c.nxtid = h.premium_user_id
WHERE
		irs.wica_status IN ('PENDING INVESTIGATION','ADMITTED - UNDER ASSESSMENT' )
		AND irs.assesment_type IN ('FATAL','OD-PI','PI')
		AND ps.clstat IN ('O','R')
		AND irs.is_latest =1	--latest status
		AND DATEDIFF(dd,c.losdat,GETDATE()) >= 168


