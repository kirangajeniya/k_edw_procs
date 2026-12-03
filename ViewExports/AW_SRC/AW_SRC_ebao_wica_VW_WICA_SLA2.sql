CREATE   VIEW [ebao_wica].[VW_WICA_SLA2]
AS
WITH sequ AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,update_time,insurer_claim_ref_no AS claim_no,mom_update_status FROM AW_SRC.ebao.vw_all_claim_T_CLM_UPDATE_MOM
WHERE mom_update_status='pass'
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
SELECT * FROM s2),
seq AS
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS recseq,insert_time,case_id FROM AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27') --WICA & Commercial
),
doc1_tm AS 
(
SELECT ROW_NUMBER() OVER (ORDER BY updated_time) AS seq,case_id,field_value
FROM AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields WHERE field_name = 'doc_eservice_sent_date1' AND region_source = 1),
doc1 AS
(SELECT lt,case_id,field_value FROM (
SELECT RANK() OVER (PARTITION BY case_id ORDER BY doc1_tm.seq DESC) AS lt, case_id,field_value FROM doc1_tm) ranked
WHERE  lt = 1),
doc2_tm AS 
(
SELECT ROW_NUMBER() OVER (ORDER BY updated_time) AS seq,case_id,field_value
FROM AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields WHERE field_name = 'doc_eservice_sent_date2' AND region_source = 1 ),
doc2 AS
(SELECT lt,case_id,field_value FROM (
SELECT RANK() OVER (PARTITION BY case_id ORDER BY doc2_tm.seq DESC) AS lt, case_id,field_value FROM doc2_tm) ranked
WHERE  lt = 1),
doc3_tm AS 
(
SELECT ROW_NUMBER() OVER (ORDER BY updated_time) AS seq,case_id,field_value
FROM AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields WHERE field_name = 'doc_eservice_sent_date3' AND region_source = 1),
doc3 AS
(SELECT lt,case_id,field_value FROM (
SELECT RANK() OVER (PARTITION BY case_id ORDER BY doc3_tm.seq DESC) AS lt, case_id,field_value FROM doc3_tm) ranked
WHERE  lt = 1),
sla_2
AS 
(

SELECT DISTINCT
TRY_CONVERT(DATE,ir.ir_route_date,120) AS [Technical Start Date],
28-DATEDIFF(dd,TRY_CONVERT(DATE,ir.ir_route_date,120),GETDATE()) [Days remaining],
'' [SLA Completion Date],
28 AS [MOM SLA Target],
ir.policy_no AS [Policy no.],
ISNULL(ir.insured_name,pt.party_name) AS [Insured's name],
o.claimant_name AS[Claimant's Name],
TRY_CONVERT(DATE,ir.ir_route_date,120) [Date iReport Routed],
ir.mom_claim_ref_no AS [IR Ref No.],
ir.mom_claim_ref_no AS [MOM Claim Ref No.], --same as above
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
w.assessment_type AS [Assessment Type],
CONVERT(DATE,COALESCE(doc1.field_value,doc2.field_value,doc3.field_value),120) AS [Date Documents Sent Through e-services],
w.PRIMA_FACIE_ADMISSIBILITY AS [Prima Facie Admissibility],
RANK() OVER	(PARTITION BY ir.mom_claim_ref_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest  
	
		FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS ir
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = ir.case_id AND w.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = ir.case_id AND o.region_source = ir.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS co ON co.claim_object_id = o.object_id AND co.region_source = o.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = ir.case_id AND p.region_source = ir.region_source
		LEFT JOIN s3 ON s3.claim_no = ir.claim_no
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party AS pt ON pt.case_id = ir. case_id AND party_role = '09' AND pt.region_source = ir.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.user_id  AND o.region_source = pu.region_source
		LEFT JOIN seq AS s ON s.case_id = ir.case_id
		LEFT JOIN doc1 ON doc1.case_id = ir.case_id
		LEFT JOIN doc2 ON doc2.case_id = ir.case_id
		LEFT JOIN doc3 ON doc3.case_id = ir.case_id
WHERE ir.region_source = 1
AND (w.PRIMA_FACIE_ADMISSIBILITY IS NOT NULL OR  w.PRIMA_FACIE_ADMISSIBILITY <> '') --Mandatory values
AND (ir.accident_time IS NOT NULL OR ir.accident_time <> '')
AND (ir.accident_desc IS NOT NULL OR ir.accident_desc <> '') 
AND (co.FINALISED_AME is not null )
and ir.ir_route_date is not null
and w.wica_status ='2002' -- WICA Status ='PENDING INVESTIGATION'
and ir.case_status IN ('1','2','3','5')
and (DATEDIFF(day,try_convert(Date,ir.ir_route_date,120),s3.insert_time) >= 28 or s3.insert_time is null) --  Drop off, need to replace getdate with MOM Claims Status Entry Date
AND ir.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
 )	
SELECT * FROM sla_2 WHERE sla_2.is_latest =1 AND sla_2.[WICA Status] = 'PENDING INVESTIGATION' AND sla_2.[Claims Status] IN ('1','2','3','5');

