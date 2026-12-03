
CREATE   VIEW premium_singapore.vw_wica_sla9
AS
-- =============================================
-- Description:	sla #9 Current Incapacity (CI) or  Permanent Incapacity (PI)
-- Notice of Computation issued, but payment not completed
--Scenario 1: If claims status change to "Settled" , then completion date is Download Date of the 1st "Settled" Claims status.
--Scenario 2
--If claim status move on from "NOC Issued" to the following claims status:
--1."No Further Action" or
--2."Suspended" or
--3."Withdrawn"or
--4."Objection" then no completion date is required because effectively this group of claims do not fall in the SLA9 criteria anymore.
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
		i.fatcmloc AS fatal_pymt_amount,
		i.fatcmdat AS fatal_pymt_date,
		i.incpcmloc AS pici_pymt_amount,
		i.incpcmdat AS pici_pymt_date ,
		i.perincap AS pici_percentage,
		i.ofadat,
		CASE WHEN i.stat ='2008' THEN Row_number() OVER	(PARTITION BY i.claim,i.mompol,i.stat ORDER BY i.recseq DESC) ELSE NULL  END AS is_latestNoC
FROM	AW_SRC.premium_singapore.ihm042 AS i
		LEFT JOIN AW_SRC.premium_singapore.sym100 AS s ON s.tabcod = 'U516' AND s.itmcod = i.stat
WHERE	i.dwldat IS NOT NULL	--represents status in draft mode
)

SELECT
		irs.ofadat AS [Technical Start Date],
		22-DATEDIFF(dd,irs.ofadat,GETDATE())AS [Days remaining],
		'' AS [SLA Completion Date],
		22 AS [MOM SLA Target],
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
		irs.assesment_type AS [Assessment Type],
		irs.fatal_pymt_amount,
		irs.fatal_pymt_date,
		irs.pici_pymt_amount,
		irs.pici_pymt_date,
		irs.pici_percentage,
		irs.status_date AS [MOM Claim Status Date]
FROM	AW_SRC.premium_singapore.clm100 AS c
		INNER JOIN AW_SRC.premium_singapore.ihm041 AS i		ON i.claim = c.claim
		INNER JOIN latest_claim_status_mom AS irs			ON irs.claim= c.claim
		LEFT JOIN latest_claim_status_mom rcnt ON irs.claim= rcnt.claim AND rcnt.is_latest+1 = irs.is_latest
		INNER JOIN AW_SRC.premium_singapore.claim_status ps	ON ps.claim = c.claim
		LEFT JOIN DM_DataStandard.premium.LoginUserMap h	ON c.nxtid = h.premium_user_id
WHERE	irs.wica_status ='NOTICE OF COMPUTATION ISSUED'
		--AND irs.is_latest =1 --latest status
		AND irs.is_latestNoC = 1
		AND ps.clstat IN ('O','R') --not closed
		AND ( rcnt.wica_status IS NULL OR		
		     (	rcnt.wica_status  <> 'SETTLED'--Settled OR --S1
				AND rcnt.wica_status NOT IN ('WITHDRAWN','SUSPENDED','NO FURTHER ACTION','OBJECTION')--s2
			 )
			)
		--AND irs.pici_percentage != 0.00
		--AND CASE WHEN irs.assesment_type = 'PI' THEN IIF(irs.pici_pymt_amount != 0 AND irs.pici_pymt_date IS NOT NULL,0,1) ELSE 1 END =1
		--AND CASE WHEN irs.assesment_type = 'FATAL' THEN IIF(irs.fatal_pymt_amount != 0 AND irs.fatal_pymt_date IS NOT NULL,0,1) ELSE 1 END =1
		--AND DATEDIFF(dd,irs.status_date,GETDATE()) >= 14 --should reflect in the sla report after 14th day from Computation issue

