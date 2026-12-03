
CREATE   VIEW [ebao_wica].[VW_WICA_SLA16]
AS
-- =============================================
-- Description:	sla #16, 2nd Claim Status Update to MOM for "pending investigation" claims
-- Criteria: Claims pending investigation or
-- =============================================
with sequ as 
(select ROW_NUMBER() OVER (ORDER BY insert_time) as seq,insert_time,update_time,insurer_claim_ref_no as claim_no,mom_update_status from AW_SRC.ebao.vw_all_claim_T_CLM_UPDATE_MOM
where mom_update_status='pass'
AND region_source = 1),
s1 as
(Select lt,claim_no,insert_time,update_time,mom_update_status FROM (
select RANK() OVER (PARTITION BY claim_no ORDER BY sequ.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status from sequ) ranked
where  lt = 1),
sequ1 as 
(select ROW_NUMBER() OVER (ORDER BY insert_time) as seq,insert_time,ins_claim_ref_no as claim_no,update_time,mom_update_status from AW_SRC.ebao.vw_all_claim_T_CLM_SUBMIT_NMC_MOM
where mom_update_status = 'pass'
AND region_source = 1),
s2 as
(Select lt,claim_no,insert_time,update_time,mom_update_status FROM (
select RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status from sequ1) ranked
where  lt = 1),
s3 as 
(
select * from s1 union 
select * from s2),
seq AS
(select ROW_NUMBER() OVER (ORDER BY insert_time) as recseq,insert_time,case_id from AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27' ) 
),
latest_claim_status_mom
AS
(
SELECT	i.mom_claim_ref_no ,
		p.policy_no,
		i.claim_no,
		w.wica_status AS  wica_status,
		w.assessment_type AS assesment_type,
		ow.FINALISED_AME AS ame,
		w.PRIMA_FACIE_ADMISSIBILITY AS primafacie_admisabiity,
		w.in_admissibility_reason AS primafacie_inadmisability_reason,
		RANK() OVER	(PARTITION BY i.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest,
		ow.FINALISED_AME,
		w.PRIMA_FACIE_ADMISSIBILITY,
		w.in_admissibility_reason,
		ISNULL(ow.MEDICAL_EXPENSE_PAID,0.0)MEDICAL_EXPENSE_PAID,
		ISNULL(ow.MCWAGES_PAID_SGD,0.0) MCWAGES_PAID_SGD,
		CONVERT(DATE,s.insert_time,120) AS status_date, 
		CASE WHEN w.assessment_type = 'PI' THEN 56 ELSE 112 END AS sla_window
		FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object o ON o.case_id = i.case_id AND w.region_source = i.region_source
LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS ow ON ow.claim_object_id = o.object_id  AND ow.region_source = o.region_source
LEFT JOIN seq AS s ON s.case_id = i.case_id

WHERE	i.region_source = 1
AND i.ir_route_date IS NOT NULL --represents the status in draft
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)


SELECT DISTINCT
		TRY_CONVERT(DATE,i.ir_route_date,120) AS [Technical Start Date],
		irs.sla_window-DATEDIFF(dd, TRY_CONVERT(DATE,i.ir_route_date,120),GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		irs.sla_window AS [MOM SLA Target],
		i.policy_no AS [Policy no.],
		ISNULL(i.insured_name,pi.party_name) AS [Insured's name],
		o.claimant_name AS [Claimant's Name],
		TRY_CONVERT(DATE,i.ir_route_date,120) AS [Date iReport Routed],
		i.mom_ireport_ref_no AS [IR Ref No.],
		i.mom_claim_ref_no AS [MOM Claim Ref No.],
		i.claim_no AS [Our Claim no.],
		CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
		ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
		i.case_status AS [Claims Status],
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
		irs.status_date AS [MOM Claim Status Date]
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id  AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.user_id  AND pu.region_source = o.region_source
		LEFT JOIN latest_claim_status_mom AS irs ON  irs.claim_no = i.claim_no
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party AS pi ON pi.case_id = i.case_id AND pi.party_role = '09' AND pi.region_source = i.region_source
		LEFT JOIN s3 AS s ON s.claim_no = i.claim_no
WHERE  i.region_source =1
		AND irs.wica_status = '2002' --'PENDING INVESTIGATION'
		AND irs.assesment_type IN ('FATAL','OD-PI','PI')
		AND irs.is_latest =1 --latest status
		AND i.case_status IN ('1','2','3','5')--not closed 
		AND ((irs.assesment_type = 'PI' AND (DateDiff(day, try_convert(DATE,i.ir_route_date,120),getdate()) >= 55))
		OR (irs.assesment_type in ('Fatal', 'OD-PI') AND (DateDiff(day, try_convert(DATE,i.ir_route_date,120),getdate() ) >= 111)))
		AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package


