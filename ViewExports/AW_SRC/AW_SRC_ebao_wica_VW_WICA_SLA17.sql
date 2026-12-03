
CREATE   VIEW [ebao_wica].[VW_WICA_SLA17]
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
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS recseq,insert_time,case_id FROM AW_SRC.ebao.vw_all_claim_t_clm_case WHERE region_source = 1 AND product_line_code  IN (N'25', N'27' ) 
)
,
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
		p.policy_no,
		i.claim_no,
		w.wica_status,
		w.assessment_type,
		s3.insert_time AS entdat,
		CASE WHEN w.wica_status IN ('2002','2004') AND w.assessment_type = 'FATAL' THEN ROW_NUMBER() OVER	(PARTITION BY i.claim_no,p.policy_no,w.assessment_type,CASE WHEN w.wica_status IN ('2002','2004') THEN 1 ELSE 0 END ORDER BY s.recseq DESC) ELSE NULL END AS is_latest_fatal,
		s.recseq,
		RANK() OVER	(PARTITION BY i.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest,
		doc1.field_value AS field_value1,
		doc2.field_value AS field_value2,
		doc3.field_value AS field_value3
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
	LEFT JOIN s3 ON s3.claim_no = i.claim_no
    LEFT JOIN seq AS s ON s.case_id = i.case_id
	LEFT JOIN doc1 ON doc1.case_id = i.case_id
	LEFT JOIN doc2 ON doc2.case_id = i.case_id
	LEFT JOIN doc3 ON doc3.case_id = i.case_id
WHERE i.region_source = 1
AND i.ir_route_date IS NOT NULL 
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
TRY_CONVERT(DATE,i.ir_route_date,120) AS [Technical Start Date],
CASE WHEN o.IS_CLAIMANT_SINGAPOREAN = 'Y' THEN 28 ELSE 83 END -DATEDIFF(dd,CONVERT(DATE,TRY_CONVERT(DATE,i.ir_route_date,120),120),GETDATE()) AS [Days remaining], -- Need to confirm the mapping for clidtycd 
'' AS [SLA Completion Date],
CASE WHEN o.IS_CLAIMANT_SINGAPOREAN = 'Y' THEN 28 ELSE 83 END AS [MOM SLA Target], -- Need to confirm the mapping for clidtycd 
i.policy_no AS [Policy no.],
ISNULL(i.insured_name,pt.party_name) AS [Insured's name],
co.claimant_name AS [Claimant's Name],
TRY_CONVERT(DATE,i.ir_route_date,120)AS [Date iReport Routed],
i.mom_ireport_ref_no AS [IR Ref No.],
i.mom_claim_ref_no AS [MOM Claim Ref No.],
i.claim_no AS [Our Claim no.],
CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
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
			WHEN w.wica_status =  '2009' Then 'OBJECTION'
			When w.wica_status =  '2010' Then 'SETTLED'
			When w.wica_status =  '2011' Then 'NO FURTHER ACTION'
			Else Null
			END AS [WICA Status],
lt.assessment_type AS [Assessment Type],
CASE WHEN o.IS_CLAIMANT_SINGAPOREAN = 'Y' THEN 'Local' ELSE 'Foreigner' END AS [Local/Foreigner], 
convert(date,COALESCE(doc1.field_value,doc2.field_value,doc3.field_value),120) AS [Date Documents Sent Through e-services]
FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON i.case_id = co.case_id AND co.region_source = i.region_source
	LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object_wica AS o ON o.claim_object_id = co.object_id AND o.region_source = co.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pt on pt.case_id = i. case_id and party_role = '09' AND pt.region_source = i.region_source
    INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id AND co.region_source = pu.region_source
    LEFT JOIN latest_claim_status_mom lt ON lt.claim_no = i.claim_no AND lt.is_latest = 1
    LEFT JOIN latest_claim_status_mom AS irs ON irs.claim_no= i.claim_no
    LEFT JOIN seq as s on s.case_id = i.case_id
	LEFT JOIN doc1 on doc1.case_id = i.case_id
	LEFT JOIN doc2 on doc2.case_id = i.case_id
	LEFT JOIN doc3 on doc3.case_id = i.case_id
 WHERE	i.region_source = 1
 AND irs.assessment_type = 'FATAL'
 AND irs.wica_status IN ('2002','2004') --Pending Investigation or Admitted-Under Investigation
 		AND irs.is_latest_fatal =1  --latest status
 		AND i.case_status in ('1','2','3','5')
		and ((o.IS_CLAIMANT_SINGAPOREAN = 'Y' and DATEDIFF(day,try_convert(date,i.ir_route_date,120),GETDATE()) >= 27) or ((o.IS_CLAIMANT_SINGAPOREAN = 'N' or o.IS_CLAIMANT_SINGAPOREAN is NULL) and DATEDIFF(day,try_convert(date,i.ir_route_date,120),GETDATE()) >= 82))
 		AND COALESCE(irs.field_value1,irs.field_value2,irs.field_value3) IS NULL --Drop off  When Dates Document Sent Through E-Services - "Entry Date" of MOM Claim Status
        AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
		;

