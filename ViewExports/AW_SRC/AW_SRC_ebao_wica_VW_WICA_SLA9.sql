
CREATE   VIEW [ebao_wica].[VW_WICA_SLA9]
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
WITH sequ AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,update_time,insurer_claim_ref_no AS claim_no,mom_update_status FROM AW_SRC.ebao.vw_all_claim_T_CLM_UPDATE_MOM
WHERE mom_update_status='pass'
AND region_source = 1),
s1 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ) ranked
WHERE  lt = 1),
sequ1 AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,ins_claim_ref_no AS claim_no,update_time,mom_update_status FROM AW_SRC.ebao.vw_all_claim_T_CLM_SUBMIT_NMC_MOM
WHERE mom_update_status = 'pass'
AND region_source = 1),
s2 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ1) ranked
WHERE  lt = 1),
s3 AS 
(
SELECT * FROM s1 UNION 
SELECT * FROM s2),
seq as
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS recseq,insert_time,case_id FROM AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
),
latest_claim_status_mom
AS
(
SELECT	i.mom_claim_ref_no,
		p.policy_no,
		i.claim_no,
		w.wica_status AS wica_status,
		w.assessment_type AS assesment_type,
		o.FINALISED_AME AS ame,
		w.PRIMA_FACIE_ADMISSIBILITY AS primafacie_admisabiity,
		w.in_admissibility_reason AS primafacie_inadmisability_reason,
		RANK() OVER	(PARTITION BY i.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest, 
		o.FINALISED_AME,
		w.PRIMA_FACIE_ADMISSIBILITY,
		w.in_admissibility_reason,
		ISNULL(o.MEDICAL_EXPENSE_PAID,0.0)tmedloc,
		ISNULL(o.MCWAGES_PAID_SGD,0.0) mcwloc,
		s3.insert_time AS status_date,
		w.FATAL_COMP_AMOUNT AS fatal_pymt_amount,
		w.FATAL_COMP_PAY_DATE AS fatal_pymt_date,
		w.PERMANENT_CURRENT_INCAPACITY_COMP_AMT AS pici_pymt_amount,
		w.PERMANENT_CURRENT_PAY_COMP_DATE AS pici_pymt_date ,
		w.PERC_PERMANENT_CURRENT_INCAPACITY AS pici_percentage,
		w.NO_FURTHER_ACTION_DATE,
		CASE WHEN w.wica_status ='2008' THEN ROW_NUMBER() OVER	(PARTITION BY i.claim_no,p.policy_no,w.wica_status ORDER BY s.recseq DESC) ELSE NULL  END AS is_latestNoC -- No mapping for recseq
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = i.case_id AND co.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS o ON o.claim_object_id = co.OBJECT_ID AND o.region_source = co.region_source
	LEFT JOIN s3 ON s3.claim_no = i.claim_no
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
	LEFT JOIN seq AS s ON s.case_id = i.case_id
WHERE i.region_source = 1
AND i.ir_route_date IS NOT NULL   
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)

SELECT DISTINCT
		CONVERT(DATE,irs.NO_FURTHER_ACTION_DATE,120) AS [Technical Start Date],
		22-DATEDIFF(dd,CONVERT(DATE,irs.NO_FURTHER_ACTION_DATE,120),GETDATE())AS [Days remaining],
		'' AS [SLA Completion Date],
		22 AS [MOM SLA Target],
		ir.policy_no AS [Policy no.],
		ISNULL(ir.insured_name,pt.party_name) AS [Insured's name],
		co.claimant_name AS [Claimant's Name],
		TRY_CONVERT(DATE,ir.ir_route_date,120) AS [Date iReport Routed],
		ir.mom_ireport_ref_no AS [IR Ref No.],
		ir.mom_claim_ref_no AS [MOM Claim Ref No.],
		ir.claim_no AS [Our Claim no.],
		CONVERT(DATE,ir.accident_time,120) AS [Date of Loss (As per EBAO System)],
		ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
		ir.case_status AS [Claims Status], --Need to confirm the values for claim_status.
		CASE 
		WHEN  irs.wica_status =  '2002' THEN 'PENDING INVESTIGATION'
		WHEN irs.wica_status =  '2003' THEN 'ADMITTED - TEMPORARY INCAPACITY'
		WHEN irs.wica_status =  '2004' THEN 'ADMITTED - UNDER ASSESSMENT'
		WHEN irs.wica_status =  '2005' THEN 'WITHDRAWN'
		WHEN irs.wica_status =  '2006' THEN 'SUSPENDED'
		WHEN irs.wica_status =  '2007' THEN 'NOTICE OF COMPUTATION ISSUED - REJECTED CLAIM'
		WHEN irs.wica_status =  '2008' THEN 'NOTICE OF COMPUTATION ISSUED'
		WHEN irs.wica_status =  '2009' THEN 'OBJECTION'
		WHEN irs.wica_status =  '2010' THEN 'SETTLED'
		WHEN irs.wica_status =  '2011' THEN 'NO FURTHER ACTION'
			ELSE NULL
			END AS [WICA Status],
		irs.assesment_type AS [Assessment Type],
		irs.fatal_pymt_amount,
		CONVERT(DATE,irs.fatal_pymt_date,120) AS fatal_pymt_date,
		irs.pici_pymt_amount,
		CONVERT(DATE,irs.pici_pymt_date,120) AS pici_pymt_date,
		irs.pici_percentage,
		CONVERT(date,irs.status_date,120) AS [MOM Claim Status Date]

FROM	AW_SRC.ebao.vw_all_claim_t_clm_case AS ir
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = ir.case_id AND co.region_source = ir.region_source
		LEFT JOIN latest_claim_status_mom AS irs ON irs.claim_no= ir.claim_no 
		LEFT JOIN s3 ON s3.claim_no = ir.claim_no
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pt on pt.case_id = ir. case_id and party_role = '09' AND pt.region_source = ir.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id  AND co.region_source = pu.region_source
Where ir.region_source =1
AND irs.wica_status = '2008'
AND irs.is_latestNoC = 1
and ir.case_status IN ('1','2','3','5') 
AND (Datediff(day,s3.insert_time,s3.update_time) >= 7 or s3.insert_time is null)
and (Datediff(day,s3.insert_time,dv_recp_date) >= 7 or s3.insert_time is null)
AND ir.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package


