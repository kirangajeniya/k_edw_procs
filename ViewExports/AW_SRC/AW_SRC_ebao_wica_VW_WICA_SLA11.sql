
CREATE   VIEW [ebao_wica].[VW_WICA_SLA11]
AS
-- =============================================
-- Description:	sla #11, Medical report for PI/OD/Medical Condition Claim
-- Medical report not received from hospital within 6 months from the date of accident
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
seq as
(select ROW_NUMBER() OVER (ORDER BY insert_time) as recseq,insert_time,case_id from AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27' ) 
)
,
latest_mom_claim_status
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
				s3.insert_time as status_date
    FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = i.case_id AND co.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS o ON o.claim_object_id = co.object_id AND o.region_source = co.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
	LEFT JOIN s3 on s3.claim_no=i.claim_no
	LEFT JOIN seq as s on s.case_id = i.case_id
WHERE i.region_source = 1
AND i.ir_route_date IS NOT NULL   
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
		Convert(date,i.accident_time,120) AS [Technical Start Date],
		168-DATEDIFF(dd,Convert(date,i.accident_time,120),GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		168 AS [MOM SLA Target],
		i.policy_no AS [Policy no.],
		ISNULL(i.insured_name,pt.party_name) AS [Insured's name],
		co.claimant_name AS [Claimant's Name],
		try_convert(date,i.ir_route_date,120) AS [Date iReport Routed],
		i.mom_ireport_ref_no AS [IR Ref No.],
		i.mom_claim_ref_no  AS [MOM Claim Ref No.],
		i.claim_NO  AS [Our Claim no.],
		Convert(date,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
		ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
		i.case_status AS [Claims Status],
		Case 
			When  irs.wica_status =  '2002' Then 'PENDING INVESTIGATION'
			When irs.wica_status =  '2003' Then 'ADMITTED - TEMPORARY INCAPACITY'
			When irs.wica_status =  '2004' Then 'ADMITTED - UNDER ASSESSMENT'
			When irs.wica_status =  '2005' Then 'WITHDRAWN'
			When irs.wica_status =  '2006' Then 'SUSPENDED'
			When irs.wica_status =  '2007' Then 'NOTICE OF COMPUTATION ISSUED - REJECTED CLAIM'
			When irs.wica_status =  '2008' Then 'NOTICE OF COMPUTATION ISSUED'
			When irs.wica_status =  '2009' Then 'OBJECTION'
			When irs.wica_status =  '2010' Then 'SETTLED'
			When irs.wica_status =  '2011' Then 'NO FURTHER ACTION'
			Else Null
			END AS [WICA Status],
		irs.assesment_type AS [Assessment Type],
		convert(date,irs.status_date,120) AS [MOM Claim Status Date] 

From    AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = i.case_id AND co.region_source = i.region_source
		LEFT JOIN latest_mom_claim_status AS irs ON irs.claim_no= i.claim_no 
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pt on pt.case_id = i. case_id and party_role = '09' AND pt.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id AND co.region_source = pu.region_source

where i.region_source = 1
AND i.case_status in ('1','2','3','5')
and irs.assesment_type IN ('FATAL','OD-PI','PI')
and irs.wica_status in ('2002','2004')
AND irs.is_latest =1
AND (DATEDIFF(day,i.accident_time,GetDate()) >= 168 or /*i.accident_time*/ irs.status_date is null)
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

