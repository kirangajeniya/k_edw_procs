
CREATE VIEW [genius_insight].[stage_coverage]
AS

/**********************************************************************************
**		Name:	[genius_insight].stage_coverage
**		Desc:	Used as the source for the genius coverage ETL.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		04/01/2013		Simon Assender	Original Version 
**		
**		Example execution: select * from aw_stg.[genius_insight].stage_coverage
**
**********************************************************************************/

WITH keyed_genius_coverages as
	(	
		SELECT 
		CAST(CAST(COMANU AS VARCHAR(6)) + CAST(COMASE AS VARCHAR(3)) + CAST(CORKRS AS VARCHAR(2)) + CAST(COSDSQ AS VARCHAR(3)) + CAST(COCVSQ AS VARCHAR(3)) AS BIGINT) AS external_key,
		CAST(CAST(COMANU AS VARCHAR(6)) + CAST(COMASE AS VARCHAR(3)) AS BIGINT) AS external_policy_key,
		CAST(CAST(COMANU AS VARCHAR(6)) + CAST(COMASE AS VARCHAR(3)) + CAST(CORKRS AS VARCHAR(2)) AS BIGINT) AS external_section_key,
		CAST(CAST(COMANU AS VARCHAR(6)) + CAST(COMASE AS VARCHAR(3)) + CAST(CORKRS AS VARCHAR(2)) + CAST(ISNULL(COSDSQ,'') AS VARCHAR(3)) AS BIGINT) AS external_section_detail_key,
		COEDNO AS endorsement_number,  
		COCTCO AS coverage_code,
		COEAEA AS exchange_rate,
		COCTCC AS coverage_category, 
		case when COCPST = 0 THEN 1991231 end AS coverage_start_date, 
		case when COCPED = 0 THEN 1991231 end AS coverage_end_date, 
		COCVLA AS limit_amount, 
		COCVLA * COEAEA AS limit_amount_USD,
		COXSAM AS excess,
		COXSAM * COEAEA AS excess_USD,
		CORAAM AS deductible_2, 
		CORAAM * COEAEA AS deductible_2_USD, 
		(isnull(ZUCO.COCVLA,0) + isnull(ZUCO.COXSAM,0) + isnull(ZUCO.CORAAM,0)) as exposure ,		
		(isnull(ZUCO.COCVLA,0) + isnull(ZUCO.COXSAM,0) + isnull(ZUCO.CORAAM,0) * ZUCO.COEAEA) as exposure_USD ,
		COCVAC AS accounting_currency, 
		(COCVA1) AS premium,
		(COCVA1) * COEAEA AS premium_USD
		FROM AW_SRC.[genius_insight].ZUCODF00_Coverage ZUCO
		
		WHERE 1=1
		--and ZUCO.COCTCO <> 'PREM'
		--AND COMANU+COMASE+CORKRS+COSDSQ+COCVSQ = '50880900101001002'
		--AND COMANU+COMASE+CORKRS+COSDSQ = '50880900101001'
	)

SELECT ISNULL(coverage_key, row_number() OVER ( ORDER BY row_key )) AS coverage_key ,
external_key, 
source_key, 
isnull(policy_key,-2) AS policy_key,
policy_mapping_key,
isnull(policy_section_key,-2) AS policy_section_key,
policy_section_mapping_key,
isnull(policy_section_detail_key,-2) AS policy_section_detail_key,
policy_section_detail_mapping_key,
endorsement_number,
coverage_type_mapping_key,
exchange_rate,
coverage_category,
coverage_start_date_key,
coverage_end_date_key,
limit_amount,
limit_amount_USD,
excess,
excess_USD,
deductible_2,
deductible_2_USD,
exposure,
exposure_USD,
accounting_currency,
premium,
premium_USD,
SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             (  ISNULL(CAST(endorsement_number AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(premium AS VARCHAR(30)),'NULL')
																+ ISNULL(CAST(exchange_rate AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(coverage_type_mapping_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(coverage_category AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(coverage_start_date_key AS VARCHAR(10)),'NULL')
																+ ISNULL(CAST(coverage_end_date_key AS VARCHAR(10)),'NULL')
																+ ISNULL(CAST(limit_amount AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(excess AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(deductible_2 AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_mapping_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_section_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_section_mapping_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_section_detail_key AS VARCHAR(20)),'NULL')
																+ ISNULL(CAST(policy_section_detail_mapping_key AS VARCHAR(20)),'NULL')
																))), 
																3, 32) AS hash_value
																
from																

(SELECT 
c.coverage_key,
s.source_key,
kgc.external_key,
kgc.external_key AS row_key,
p.policy_key,
p.policy_mapping_key,
ps.policy_section_key,
ps.policy_section_mapping_key,
psd.policy_section_detail_key,
psd.policy_section_detail_mapping_key,
kgc.endorsement_number,
ct.coverage_type_mapping_key,
kgc.exchange_rate,
kgc.coverage_category,
etl.dbo.get_day_key(CAST(AW_STG.dbo.century_date_format_to_date(kgc.coverage_start_date) AS date)) AS coverage_start_date_key,
etl.dbo.get_day_key(CAST(AW_STG.dbo.century_date_format_to_date(kgc.coverage_end_date) AS date)) AS coverage_end_date_key,
kgc.limit_amount,
kgc.limit_amount_USD,
kgc.excess,
kgc.excess_USD,
kgc.deductible_2,
kgc.deductible_2_USD,
kgc.exposure,
kgc.exposure_USD,
kgc.accounting_currency
,kgc.premium
,kgc.premium_USD
FROM
keyed_genius_coverages kgc
CROSS JOIN INSIGHT..sources s
LEFT JOIN INSIGHT.mapping.coverages c
	ON kgc.external_key = c.external_key
	AND c.source_key = s.source_key
	AND c.end_day_key IS NULL 
LEFT JOIN INSIGHT.mapping.coverage_types ct
	ON kgc.coverage_code = ct.coverage_type_code
	AND ct.source_key = s.source_key

LEFT JOIN INSIGHT.mapping.policies p
	ON kgc.external_policy_key = p.external_key
	AND p.source_key = s.source_key
	
LEFT JOIN INSIGHT.mapping.policy_sections ps
	ON kgc.external_section_key = ps.external_key
	AND ps.source_key = s.source_key	
	
LEFT JOIN INSIGHT.mapping.policy_section_details psd
	ON kgc.external_section_detail_key = psd.external_key
	AND psd.source_key = s.source_key
	
WHERE s.source_name = 'GENIUS'
) source_data

