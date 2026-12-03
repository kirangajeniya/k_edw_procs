
CREATE   VIEW [ebao_wica].[VW_WICA_SLA19]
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
FROM AW_SRC.ebao.vw_all_claim_wica_letter_additional_fields WHERE field_name = 'doc_eservice_sent_date2' AND region_source = 1),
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
latest_claim_status_mom
AS 
(
SELECT	i.mom_claim_ref_no ,
		P.policy_no,
		i.claim_no,
		w.wica_status AS wica_status,
		w.assessment_type,
		TRY_CONVERT(DATE,s.insert_time,120)AS entdat,
		w.PERC_PERMANENT_CURRENT_INCAPACITY,
		ISNULL(ow.MEDICAL_EXPENSE_PAID,0.0)tmedloc,
		ISNULL(ow.MCWAGES_PAID_SGD,0.0) mcwloc,
		TRY_CONVERT(DATE,w.NO_FURTHER_ACTION_DATE,120) AS NO_FURTHER_ACTION_DATE,
		s.recseq,
		RANK() OVER	(PARTITION BY i.claim_no,i.policy_no ORDER BY s.recseq DESC) AS is_latest,
		CASE WHEN w.wica_status ='2009' THEN ROW_NUMBER() OVER	(PARTITION BY i.claim_no,i.policy_no,w.wica_status ORDER BY s.recseq DESC) ELSE NULL  END AS is_latestObj
	FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS ow ON ow.claim_object_id = o.object_id  AND ow.region_source = o.region_source
	LEFT JOIN seq AS s ON s.case_id = i.case_id

WHERE	i.region_source = 1
AND i.ir_route_date IS NOT NULL
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
IIF(irs.wica_status='2009',TRY_CONVERT(DATE,w.notification_objection_received_date,120),irs.NO_FURTHER_ACTION_DATE) AS [Technical Start Date],
IIF(irs.wica_status='2009',7,15)+IIF((irs.wica_status = '2008'  AND TRY_CONVERT(NUMERIC,irs.PERC_PERMANENT_CURRENT_INCAPACITY) > 0.0),7,0) - DATEDIFF(dd,IIF(irs.wica_status='2009',w.notification_objection_received_date,irs.NO_FURTHER_ACTION_DATE),GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
IIF(irs.wica_status='2009',7,15)+IIF((irs.wica_status = '2008'  AND TRY_CONVERT(NUMERIC,irs.PERC_PERMANENT_CURRENT_INCAPACITY) > 0.0),7,0) AS [MOM SLA Target],
i.policy_no AS [Policy no.],
ISNULL(i.insured_name,pi.party_name) AS [Insured's name],
o.claimant_name AS [Claimant's Name],
TRY_CONVERT(DATE,i.ir_route_date,120) AS [Date iReport Routed],
i.mom_ireport_ref_no AS [IR Ref No.],
i.mom_claim_ref_no AS [MOM Claim Ref No.],
i.claim_no AS [Our Claim no.],
TRY_CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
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
w.assessment_type AS [Assessment Type],
TRY_CONVERT(DATE,irs.entdat,120) AS [MOM Claims Status Entry Date], 
TRY_CONVERT(DATE,irs.NO_FURTHER_ACTION_DATE,120) AS [Issued Date for NOC]

FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id  AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.user_id  AND o.region_source = pu.region_source
		LEFT JOIN latest_claim_status_mom AS irs ON  irs.claim_no = i.claim_no
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party AS pi ON pi.case_id = i.case_id AND pi.party_role = '09' AND pi.region_source = i.region_source
		LEFT JOIN s3 as s on s.claim_no = i.claim_no
		LEFT JOIN doc1 on doc1.case_id = i.case_id
		LEFT JOIN doc2 on doc2.case_id = i.case_id
		LEFT JOIN doc3 on doc3.case_id = i.case_id
		
WHERE i.region_source = 1
AND i.case_status IN ('1','2','3','5')--not closed 
and irs.wica_status in ('2007','2008','2009')
AND ((irs.wica_status != '2008' and w.PERMANENT_CURRENT_PAY_COMP_DATE is null)
OR (irs.PERC_PERMANENT_CURRENT_INCAPACITY != '0.00' and DateDiff(day,s.update_time, getdate()) >= 14)
OR (irs.wica_status != '2007' and DateDiff(day,s.update_time, getdate()) >= 14)
OR (irs.wica_status != '2009' and DateDiff(day,s.update_time,COALESCE(doc1.field_value,doc2.field_value,doc3.field_value)) >= 7))
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

