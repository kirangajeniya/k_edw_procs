
CREATE   VIEW [ebao_wica].[VW_WICA_SLA14]
AS
-- =============================================
-- Description:	sla #14, Any withdrawal of claims
-- Criteria: Claims Withdrawn and not notified to MOM yet. Once notified/submitted to MOM, the Claims should be dropped out of SLA report.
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
AND region_source = 1
),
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
SELECT	i.mom_claim_ref_no ,
		p.policy_no,
		i.claim_no,
		w.wica_status AS wica_status,
		w.assessment_type,
		RANK() OVER	(PARTITION BY i.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest,
		CASE WHEN w.wica_status ='2005' THEN Row_number() OVER	(PARTITION BY i.claim_no,p.policy_no,w.wica_status ORDER BY s.recseq DESC) ELSE NULL  END AS is_latest_wd,
		ISNULL(o.MEDICAL_EXPENSE_PAID,0.0)tmedloc,
		ISNULL(o.MEDICAL_EXPENSE_PAID,0.0) mcwloc,
		s3.insert_time as status_date,
		w.WITHDRAW_date,
		i.insert_time AS [SubmittedtoMOMDate],
		s.recseq
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON i.case_id = co.case_id AND i.region_source = co.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica as o ON co.object_id = o.claim_object_id AND co.region_source = o.region_source 
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON i.case_id = w.case_id AND i.region_source = w.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON i.case_id = p.case_id AND i.region_source = p.region_source
	LEFT JOIN s3 on i.claim_no = s3.claim_no
    LEFT JOIN seq as s on i.case_id = s.case_id
	WHERE  i.region_source = 1
	AND i.ir_route_date IS NOT NULL
	AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
		convert(date,irs.WITHDRAW_date,120) AS [Technical Start Date],
		7 - DATEDIFF(dd,convert(date,irs.WITHDRAW_date,120),GETDATE()) AS [Days remaining],
		'' AS [SLA Completion Date],
		7 AS [MOM SLA Target],
		i.policy_no AS [Policy no.],
		ISNULL(i.insured_name,pt.party_name) AS [Insured's name],
		co.claimant_name AS [Claimant's Name],
		try_convert(date,i.ir_route_date,120) AS [Date iReport Routed],
		i.mom_ireport_ref_no AS [IR Ref No.],
		i.mom_claim_ref_no AS [MOM Claim Ref No.],
		i.claim_no AS [Our Claim no.],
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
		irs.assessment_type AS [Assessment Type],
		convert(date,irs.status_date,120) AS [MOM Claim Status Date],
		Convert(date,irs.SubmittedtoMOMDate,120) as SubmittedtoMOMDate

From    AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON i.case_id = co.case_id AND co.region_source = i.region_source
		LEFT JOIN latest_mom_claim_status AS irs ON i.claim_no= irs.claim_no AND irs.is_latest = 1 
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pt on i.case_id = pt.case_id and party_role = '09' AND pt.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id AND co.region_source = pu.region_source
        

where i.region_source = 1
AND irs.is_latest_wd=1		--latest status
and irs.wica_status ='2005'
and i.case_status in ('1','2','3','5')
and (DATEDIFF(dd,irs.status_date,GETDATE()) >= 6 or irs.status_date is null)
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

