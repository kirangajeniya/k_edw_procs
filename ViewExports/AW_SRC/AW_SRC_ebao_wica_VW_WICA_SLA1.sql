
CREATE   VIEW [ebao_wica].[VW_WICA_SLA1]
AS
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
s2 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ1) ranked
WHERE  lt = 1),
s3 AS 
(
SELECT * FROM s1 UNION 
SELECT * FROM s2)
SELECT DISTINCT
TRY_CONVERT(DATE,i.ir_route_date,120) AS [Technical Start Date],
7-DATEDIFF(dd,ISNULL(TRY_CONVERT(DATE,i.ir_route_date,120),s.insert_time),GETDATE()) AS [Days remaining], --no mapping for entdat
'' AS [SLA Completion Date],
7 AS [MOM SLA Target],
ISNULL(i.policy_no,i.policy_no) AS [Policy no.],
i.insured_name AS [Insured's name],
o.claimant_name AS [Claimant's Name],
TRY_CONVERT(DATE,i.ir_route_date,120) AS [Date iReport Routed],
i.mom_ireport_ref_no AS [IR Ref No.],
i.mom_claim_ref_no AS [MOM Claim Ref No.],
i.claim_no AS [Our Claim no.],
TRY_CONVERT(VARCHAR,CASE WHEN LEN(i.accident_time) < 10 THEN TRY_CONVERT(DATE,i.accident_time,3)
							ELSE TRY_CONVERT(DATE,i.accident_time,103)
							END,120) AS [Date of Loss (As per iReport)],
TRY_CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
ISNULL(pu.real_name,'Uncoded') AS [Claim Handler], 
i.case_status AS [Claims Status],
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
  END  AS [WICA Status],
w.assessment_type AS [Assessment Type],
p.is_correct_policy_no AS [Correct Policy?],
p.incorrect_policy_reason AS [Incorrect reason]
 FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id  AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.user_id AND  o.region_source = pu.region_source
		LEFT JOIN s3 AS s ON s.claim_no = i.claim_no 
WHERE i.region_source = 1
AND p.is_correct_policy_no != 'N'
AND (DATEDIFF(DAY,TRY_CONVERT(DATE,i.ir_route_date,120),s.insert_time) >= 7 )
AND i.case_status IN ('1','2','3','5')
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package


