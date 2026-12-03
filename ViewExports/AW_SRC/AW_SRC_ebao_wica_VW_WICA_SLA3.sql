
CREATE   VIEW [ebao_wica].[VW_WICA_SLA3]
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
WHERE mom_update_status = 'pass'
AND region_source = 1),
s2 AS
(SELECT lt,claim_no,insert_time,update_time,mom_update_status  FROM (
SELECT RANK() OVER (PARTITION BY claim_no ORDER BY sequ1.seq DESC) AS lt, claim_no ,insert_time,update_time,mom_update_status FROM sequ1) ranked
WHERE  lt = 1),
s3 AS 
(
SELECT * FROM s1 UNION 
SELECT * FROM s2)

SELECT DISTINCT
CONVERT(DATE,i.notice_time,120) AS [Technical Start Date],
21-DATEDIFF(dd,i.notice_time,GETDATE()) AS [Days remaining],
'' AS [SLA Completion Date],
21 AS [MOM SLA Target],
i.policy_no AS [Policy no.],
ISNULL(i.insured_name,PI.party_name) AS [Insured's name],
ISNULL(o.claimant_name,cl.claimant_name) AS [Claimant's Name],
i.claim_no AS [Our Claim no.],
CONVERT(DATE,i.accident_time,120) AS [Date of Loss (As per EBAO System)],
ISNULL(pu.real_name,'Uncoded') AS [Claim Handler],
i.case_status AS [Claims Status],
CONVERT(DATE,i.notice_time,120) [Date of Nofication]
	FROM AW_SRC.ebao.vw_all_claim_t_clm_case AS i
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS o ON o.case_id = i.case_id AND o.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_case_wica AS w ON w.case_id = i.case_id  AND w.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_policy AS p ON p.case_id = i.case_id AND p.region_source = i.region_source
		INNER JOIN AW_SRC.ebao.vw_all_pub_t_pub_user AS pu ON o.[owner_id] = pu.USER_ID AND o.region_source = pu.region_source   
		LEFT JOIN (SELECT B.claimant_name,C.*,ROW_NUMBER() OVER(PARTITION BY C.claim_no ORDER BY B.claimant_id)AS crn  FROM AW_SRC.ebao.vw_all_claim_t_clm_case C LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_object AS B ON B.case_id = C.case_id  AND C.region_source = B.region_source WHERE C.region_source = 1) AS cl ON cl.claim_no = i.claim_no AND cl.crn = 1 AND cl.region_source = i.region_source
		LEFT JOIN AW_SRC.ebao.vw_all_claim_t_clm_party AS pi ON pi.case_id = i.case_id AND pi.party_role = '09'AND pi.region_source = i.region_source
		LEFT JOIN s3 AS s ON s.claim_no = i.claim_no
		
WHERE i.region_source = 1
AND p.new_regime_allowed = 'Y' AND --WICA 2021 stat code new regime 
w.clm_travel_to_from_work = 'NO' --TTFW stat code - No
AND w.non_report_injuries = 'Y' --Non-Reportable injuries Stat Code 
AND i.case_status IN ('1','2','3','5')  
AND ((DATEDIFF(DAY,i.notice_time,s.insert_time) >= 21) OR s.insert_time IS NULL) --drop off
AND i.product_line_code  IN (N'25', N'27' ) --Work Injury Compensation &  --Commercial Package

