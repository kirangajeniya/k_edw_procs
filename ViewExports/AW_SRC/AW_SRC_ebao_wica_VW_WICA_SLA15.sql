
CREATE   VIEW [ebao_wica].[VW_WICA_SLA15]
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
doc1_tm as 
(
select ROW_NUMBER() OVER (ORDER BY updated_time) as seq,case_id,field_value
from AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields where field_name = 'doc_eservice_sent_date1' AND region_source = 1),
doc1 as
(Select lt,case_id,field_value FROM (
select RANK() OVER (PARTITION BY case_id ORDER BY doc1_tm.seq desc) AS lt, case_id,field_value from doc1_tm) ranked
where  lt = 1),
doc2_tm as 
(
select ROW_NUMBER() OVER (ORDER BY updated_time) as seq,case_id,field_value
from AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields where field_name = 'doc_eservice_sent_date2' AND region_source = 1),
doc2 as
(Select lt,case_id,field_value FROM (
select RANK() OVER (PARTITION BY case_id ORDER BY doc2_tm.seq desc) AS lt, case_id,field_value from doc2_tm) ranked
where  lt = 1),
doc3_tm as 
(
select ROW_NUMBER() OVER (ORDER BY updated_time) as seq,case_id,field_value
from AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields where field_name = 'doc_eservice_sent_date3' AND region_source = 1),
doc3 as
(Select lt,case_id,field_value FROM (
select RANK() OVER (PARTITION BY case_id ORDER BY doc3_tm.seq desc) AS lt, case_id,field_value from doc3_tm) ranked
where  lt = 1)

SELECT DISTINCT 
try_convert(DATE,i.ir_route_date,120) AS [Technical Start Date],
30-DATEDIFF(dd, try_convert(DATE,i.ir_route_date,120), GETDATE()) [Days remaining],
'' [SLA Completion Date],
30 AS [MOM SLA Target],
i.policy_no AS [Policy no.],
ISNULL(i.insured_name,pi.party_name) AS [Insured's name],
o.claimant_name AS[Claimant's Name],
TRY_CONVERT(DATE, try_convert(DATE,i.ir_route_date,120),120) [Date iReport Routed],
i.mom_ireport_ref_no AS [IR Ref No.],
i.mom_claim_ref_no AS [MOM Claim Ref No.],
i.claim_no AS [Our Claim no.],
TRY_CONVERT(VARCHAR,CASE WHEN LEN(i.accident_time) < 10 THEN TRY_CONVERT(DATE,i.accident_time,3)
							ELSE TRY_CONVERT(DATE,i.accident_time,103)
							END,120) AS [Date of Loss (As per iReport)],
TRY_CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
i.case_status AS[Claims Status],
Case
When  w.wica_status =  '2002' Then 'PENDING INVESTIGATION'
When w.wica_status =  '2003' Then 'ADMITTED - TEMPORARY INCAPACITY'
When w.wica_status =  '2004' Then 'ADMITTED - UNDER ASSESSMENT'
When w.wica_status =  '2005' Then 'WITHDRAWN'
When w.wica_status =  '2006' Then 'SUSPENDED'
When w.wica_status =  '2007' Then 'NOTICE OF COMPUTATION ISSUED - REJECTED CLAIM'
When w.wica_status =  '2008' Then 'NOTICE OF COMPUTATION ISSUED'
When w.wica_status =  '2009' Then 'OBJECTION'
When w.wica_status =  '2010' Then 'SETTLED'
When w.wica_status =  '2011' Then 'NO FURTHER ACTION'
Else Null
  END AS [WICA Status],
w.assessment_type AS [Assessment Type],
w.is_doa_correct AS [DOA iReport correct?],
TRY_CONVERT(date,COALESCE(doc1.field_value,doc2.field_value,doc3.field_value),120) AS [Date Documents Sent Through e-services]
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS ow ON ow.claim_object_id = o.object_id  AND ow.region_source = o.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.user_id AND pu.region_source = o.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pi on pi.case_id = i.case_id and pi.party_role = '09' AND pi.region_source = i.region_source
		LEFT JOIN (SELECT  c.claim_no,c.mom_claim_ref_no,po.policy_no,ROW_NUMBER() OVER (Partition BY c.claim_no ORDER BY s.recseq DESC) AS rn,wi.doc_eservice_sent_date1,wi.doc_eservice_sent_date2,wi.doc_eservice_sent_date3,wi.wica_status,wi.assessment_type,c.region_source
				   FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS c
				   LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS po ON po.case_id = c.case_id AND po.region_source = c.region_source
				   LEFT JOIN seq as s ON s.case_id = c.case_id
				   LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS wi ON wi.case_id = c.case_id AND wi.region_source = c.region_source
				   WHERE c.region_source = 1
				   AND c.ir_route_date IS NOT NULL
				   AND c.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
                	) t ON i.claim_no = t.claim_no AND t.rn =1 AND t.region_source = i.region_source
		LEFT JOIN s3 as s on s.claim_no = i.claim_no
		LEFT JOIN doc1 on doc1.case_id = i.case_id
		LEFT JOIN doc2 on doc2.case_id = i.case_id
		LEFT JOIN doc3 on doc3.case_id = i.case_id
WHERE i.region_source =1
 AND  p.new_regime_allowed = 'Y' --WICA 2021 stat code
		AND w.non_report_injuries = 'N' --Non-Reportable injuries Stat Code - No 	
AND (w.PRIMA_FACIE_ADMISSIBILITY is not null or  w.PRIMA_FACIE_ADMISSIBILITY <> '') --Mandatory values
and (i.accident_time is not null or i.accident_time <> '')
and (i.accident_desc is not null or i.accident_desc <> '')
and (ow.FINALISED_AME is not null)
AND ((DateDiff(day, try_convert(DATE,i.ir_route_date,120), s.insert_time) >= 29) 
OR (s.insert_time IS NULL or s.insert_time = ''))
AND  ( w.is_doa_correct = 'N')--DOA iReport correct? ï¿½ No
AND i.case_status IN ('1','2','3','5') 
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package;

