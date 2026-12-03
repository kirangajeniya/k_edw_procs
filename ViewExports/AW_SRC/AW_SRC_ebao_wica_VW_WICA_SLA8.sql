
CREATE   VIEW [ebao_wica].[VW_WICA_SLA8]
AS
WITH sequ AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,update_time,insurer_claim_ref_no AS claim_no,mom_update_status FROM AW_SRC.ebao.vw_all_claim_T_CLM_UPDATE_MOM
WHERE mom_update_status='pass'
AND region_source = 1),
s1 AS
(Select lt,claim_no,insert_time,update_time,mom_update_status FROM (
select RANK() OVER (PARTITION BY claim_no ORDER BY sequ.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status from sequ) ranked
where  lt = 1),
sequ1 as 
(select ROW_NUMBER() OVER (ORDER BY insert_time) as seq,insert_time,ins_claim_ref_no as claim_no,update_time,mom_update_status from AW_SRC.ebao.vw_all_claim_T_CLM_SUBMIT_NMC_MOM
where mom_update_status = 'pass'
AND region_source = 1),
s2 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ1) ranked
WHERE  lt = 1),
s3 AS 
(
SELECT * FROM s1 UNION 
SELECT * FROM s2),
seq AS
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS recseq,insert_time,case_id FROM AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
),
sla_8
AS
(
SELECT	ir.mom_claim_ref_no ,
		p.policy_no,
		ir.claim_no,
		w.wica_status,
		w.assessment_type,
		o.FINALISED_AME AS ame,
		w.PRIMA_FACIE_ADMISSIBILITY AS primafacie_admisabiity,
		w.in_admissibility_reason AS primafacie_inadmisability_reason,
		RANK() OVER	(PARTITION BY ir.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest, 
		o.FINALISED_AME,
		w.PRIMA_FACIE_ADMISSIBILITY,
		w.in_admissibility_reason,
		ISNULL(o.MEDICAL_EXPENSE_PAID,0.0)tmedloc,
		ISNULL(o.MCWAGES_PAID_SGD,0.0) mcwloc,
		p.new_regime_allowed,
		MIN(CASE WHEN w.wica_status IN ('2003','2004') THEN s3.insert_time END) OVER (PARTITION BY ir.claim_no,p.policy_no) AS [StatusDate], --no mapping for entdat
		MIN(CASE WHEN w.wica_status IN ('2003','2004') AND ir.insert_time IS NOT NULL  THEN s3.insert_time END) OVER (PARTITION BY ir.claim_no ) AS Mom_informeddate  --no mapping for entdat
FROM	AW_SRC.ebao.vw_all_claim_t_clm_case AS ir
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = ir.case_id AND w.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = ir.case_id AND co.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS o ON o.claim_object_id = co.object_id AND o.region_source = o.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = ir.case_id AND p.region_source = ir.region_source
		LEFT JOIN s3 ON s3.claim_no=ir.claim_no
		LEFT JOIN seq AS s ON s.case_id = ir.case_id
WHERE ir.region_source = 1
AND ir.ir_route_date IS NOT NULL
AND ir.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
CONVERT(DATE,irs.StatusDate,120) AS [Technical Start Date], 
21-DATEDIFF(dd,CONVERT(DATE,irs.StatusDate,120),GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
21 AS [MOM SLA Target],
ir.policy_no AS [Policy no.],
ISNULL(ir.insured_name,pt.party_name) AS [Insured's name],
co.claimant_name AS [Claimant's Name],
TRY_CONVERT(DATE,ir.ir_route_date,120) AS [Date iReport Routed],
ir.mom_ireport_ref_no AS [IR Ref No.],
ir.mom_claim_ref_no AS [MOM Claim Ref No.],
ir.claim_no AS [Our Claim no.],
CONVERT(DATE,ir.accident_time,120) AS [Date of Loss (As per EBAO System)],
ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
ir.case_status AS [Claims Status],
CASE 
WHEN  w.wica_status =  '2002' THEN 'PENDING INVESTIGATION'
WHEN w.wica_status =  '2003' THEN 'ADMITTED - TEMPORARY INCAPACITY'
WHEN w.wica_status =  '2004' THEN 'ADMITTED - UNDER ASSESSMENT'
WHEN w.wica_status =  '2005' THEN 'WITHDRAWN'
WHEN w.wica_status =  '2006' THEN 'SUSPENDED'
WHEN w.wica_status =  '2007' THEN 'NOTICE OF COMPUTATION ISSUED - REJECTED CLAIM'
WHEN w.wica_status =  '2008' THEN 'NOTICE OF COMPUTATION ISSUED'
WHEN w.wica_status =  '2009' THEN 'OBJECTION'
WHEN w.wica_status =  '2010' THEN 'SETTLED'
WHEN w.wica_status =  '2011' THEN 'NO FURTHER ACTION'
ELSE NULL
  END AS [WICA Status],
irs.assessment_type AS [Assessment Type],
CONVERT(DATE,irs.Mom_informeddate,120) AS [Date Informed MOM that claim is admitted],
CONVERT(DATE,d.dv_recp_date,120) AS [DV Recp Date],
CONVERT(DATE,irs.StatusDate,120) AS  [Date of Nofication] 

FROM	AW_SRC.ebao.vw_all_claim_t_clm_case AS ir
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = ir.case_id AND w.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = ir.case_id AND co.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS o ON o.claim_object_id = co.object_id and o.region_source = co.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party AS pt ON pt.case_id = ir. case_id AND party_role = '09' AND pt.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = ir.case_id AND p.region_source = ir.region_source
		LEFT JOIN s3 ON s3.claim_no=ir.claim_no
		LEFT JOIN sla_8 AS irs ON irs.claim_no= ir.claim_no
		LEFT JOIN (SELECT claim_no,dv_recp_date,ROW_NUMBER() OVER(PARTITION BY claim_no ORDER BY t.insert_time DESC) AS dvrn,i.region_source
		            FROM  AW_SRC.ebao.vw_all_claim_t_clm_case AS i 
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object co ON co.case_id = i.case_id AND co.region_source = i.region_source
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_item it ON it.object_id=co.object_id AND it.region_source = co.region_source
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_settle s ON i.case_id = s.case_id AND i.region_source = s.region_source
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_settle_item AS r ON r.item_id = it.item_id AND r.region_source = it.region_source
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_reserve_his hi ON hi.item_id = it.item_id AND hi.region_source = it.region_source
					LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_transaction AS t ON t.trans_id = hi.trans_id AND t.region_source = hi.region_source
		            WHERE  i.region_source = 1 AND ISNULL(s.settle_status, 'CLOSED')='OPEN'  AND r.sub_coverage_wica IN ('MEDICAL_EXPENSES','MEDICAL_LEAVE_WAGES')
					AND i.product_line_code  IN (N'25', N'27' ) 
					) d ON d.claim_no = ir.claim_no AND d.dvrn =1 AND d.region_source = ir.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id AND pu.region_source = co.region_source
WHERE ir.region_source = 1
AND irs.wica_status IN ('2003','2004') -- ADMITTED - TEMPORARY INCAPACITY or ADMITTED - UNDER ASSESSMENT
and ir.case_status IN ('1','2','3','5')
and p.new_regime_allowed ='Y' -- WICA before 2021
and (DATEDIFF(day,s3.update_time,d.dv_recp_date) >= 21  or d.dv_recp_date is null)
AND ir.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

