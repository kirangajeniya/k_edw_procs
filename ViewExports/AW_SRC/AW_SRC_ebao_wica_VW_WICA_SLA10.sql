
CREATE   VIEW [ebao_wica].[VW_WICA_SLA10]
AS
WITH sequ AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,update_time,insurer_claim_ref_no AS claim_no,mom_update_status FROM AW_SRC.ebao.vw_all_claim_t_clm_update_mom
WHERE mom_update_status='pass'
AND region_source = 1
),
s1 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ) ranked
WHERE  lt = 1),
sequ1 AS 
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS seq,insert_time,ins_claim_ref_no AS claim_no,update_time,mom_update_status FROM AW_SRC.ebao.vw_all_claim_T_CLM_SUBMIT_NMC_MOM
WHERE mom_update_status = 'pass'
AND region_source = 1
),
s2 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ1) ranked
WHERE  lt = 1),
s3 AS 
(
SELECT * FROM s1 UNION 
SELECT * FROM s2),
seq AS
(SELECT ROW_NUMBER() OVER (ORDER BY insert_time) AS recseq,insert_time,case_id FROM AW_SRC.ebao.vw_all_claim_t_clm_case 
WHERE region_source = 1 
AND product_line_code  IN (N'25', N'27' ) 
)
,
latest_claim_status_mom
AS 
(
SELECT	i.mom_claim_ref_no ,
		p.policy_no,
		i.claim_no,
		w.wica_status,
		w.assessment_type,
		s3.insert_time as entdat,
		RANK() OVER	(PARTITION BY i.claim_no,p.policy_no ORDER BY s.recseq DESC) AS is_latest
From AW_SRC.ebao.vw_all_claim_t_clm_case AS i
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
    LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
	LEFT JOIN s3 on s3.claim_no = i.claim_no 
	LEFT JOIN seq as s on s.case_id = i.case_id
	WHERE i.ir_route_date IS NOT NULL  
	AND i.region_source = 1
	AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package
)
SELECT DISTINCT
try_convert(date,i.ir_route_date,120) AS [Technical Start Date],
224-DATEDIFF(dd,try_convert(date,i.ir_route_date,120),GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
224 AS [MOM SLA Target],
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
irs.assessment_type AS [Assessment Type],
convert(date,irs.entdat,120) AS [MOM Claims Status Entry Date] 

FROM	AW_SRC.ebao.vw_all_claim_t_clm_case AS i
        LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS co ON co.case_id = i.case_id AND co.region_source = i.region_source
		LEFT JOIN latest_claim_status_mom AS irs ON irs.claim_no= i.claim_no 
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party as pt on pt.case_id = i. case_id and party_role = '09' AND pt.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON co.[owner_id] = pu.user_id AND pu.region_source = co.region_source  

Where i.region_source = 1
AND irs.assessment_type IN ('OD-PI','PI')
AND irs.wica_status NOT IN ('2010'--Settled OR --
					,'2005'--Withdrawn OR
					,'2011'--No Further Action or
					,'2006'--Suspended or
					,'2007'--Notice of Computation Issued - Rejected or
					,'2008'--Notice of Computation Issued
					)
and i.case_status IN ('1','2','3','5')
and Datediff(day, try_convert(date,i.ir_route_date,120),GEtdate()) >= 233
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

