-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_TDS_Claims


CREATE PROCEDURE Dragon.usp_load_TDS_Claims
AS 

	/*****************************************************************************

			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
	**
	**		11/14/19	CDA				1.00			Initial Script
			
	******************************************************************************/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			/*--set Source key --*/
			DECLARE @source_key TINYINT
			SELECT @source_key = source_key 
			FROM insight.dbo.sources WITH (NOLOCK)
			WHERE source_name = 'Dragon'
			
			TRUNCATE TABLE edw_staging.dbo.map_drw_cov_occ

			INSERT INTO edw_staging.dbo.map_drw_cov_occ
			select distinct policycode,COV_FLG_1
			from EDW_STAGING.dbo.STG_CBE_Coverage_DRW cov 
			where cov.coveragetype='Occurrence'

			DECLARE @DaysToStage INT,@stagingdate DATETIME
			SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_dragon_days_to_stage'
			select @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)

			truncate table EDW_STAGING.dragon.tds_claims

			-- CLAIM PAYMENTS

			INSERT INTO EDW_STAGING.dragon.tds_claims (
				   [CLM_CD]
				  ,[SEC_CD]
				  ,[CLM_TRN_HDR_CD]
				  ,[CLM_TRN_AMT_CD]
				  ,[DIRECT_PLCY_CD]
				  ,[DIRECT_SECT_CD]
				  ,[DIRECT_SECT_DTL_CD]
				  ,[DIRECT_COV_CD]
				  ,[DIRECT_MSTR_PLCY_SD_CD]
				  ,[DIRECT_MSTR_PLCY_CD]
				  ,[RI_PLCY_CD]
				  ,[RI_SECT_CD]
				  ,[RI_ATTCH_SQ]
				  ,[ORIG_CURR]
				  ,[OUTSNG_PAYMNT]
				  ,[OUTSNG_TYP]
				  ,[FGU_AMT]
				  ,[CLM_MVMT_TYP2]
				  ,[STAT_HDR_SQ]
				  ,[STAT_SEC_SQ]
				  ,[PAYMNT_DT]
				  ,[ENTRY_DT]
				  ,[CLM_DT_PIAD_FROM]
				  ,[CLM_DT_PAID_TO]
				  ,[RPTNG_DT]
				  ,[POSTNG_DT]
				  ,[TRANS_DT]
				  ,[TRANS_AMT]
				  ,[MVMT_AMT]
				  ,[TRANS_AMT_USD]
				  ,[MVMT_AMT_USD]
				  ,[AUTH_STS]
				  ,[OS_STS]
				  ,[PAYEE_CD]
				  ,[CLM_USR_CD]
				  ,[AMT_RETAINED_FLAG]
				  ,[Genius_TRANS_DT]
				  ,[CLM_PMT_AUTH]
				  ,[CLM_PMT_AUTH_DATE]
				  ,[CLM_PMT_AUTH_TIME]
				  ,[CLM_TXN_ASLOB]
				  ,[ClaimTransactionFXRate]
				  ,[ICP]
				  ,[ICPFlag]
				  ,[policycode]
				  ,[loaded_by_sub_query]
				  ,[clm100_class]
				  ,[riskgp]
				  ,[transaction_date]
				  ,[hash_byte_audit_number]
				  ,[concatenated_audit_string]
				  ,[audit_number]
				  ,[reporting_currency_code_1]
				  ,[reporting_currency_code_2]
				  ,[reporting_currency_rate_1]
				  ,[reporting_currency_rate_2]
				  ,[override_currency_flag]
				  ,[source_key]
				  ,[REINSDESIGNATIONCODE1]
				  ,[REINSDESIGNATIONCODE2]
				  ,[edw_audit_number]
				  ,[settlement_currency_code]
				  ,[PostingDate]
				  ,TRANSACTIONTYPE
				  ,EDW_TRAN_CHECK
				  ,TRANSACTION_NOTE
				  ,TRANSACTION_REF
				  ,RI_ATTACHMENT_SEQUENCE
				  ,TRANSACTION_INS_CD
				  ,FINPRODGROUP	
				  ,RESERVEGROUP	
				  ,COVERAGE	
				  ,INVOICE_NUMBER	
				  ,MEDICAL_1099	
				  ,ATTORNEY_1099	
				  ,CLAIMANT_OTHER_INCOME_1099	
				  ,PAYMENTMETHOD
				  ,PAYMENTDELIVERYTYPE
				  ,REC_PAY_FLAG
				  ,PAYMENT_COMMENT
				  ,ROUTING_NUMBER
				  ,ACCOUNT_NUMBER					
				  ,STANDARD_ENTRY_CLASS_CODE
	  )				
			SELECT
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [CLM_CD],
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [SEC_CD],
				  cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_HDR_CD],
				  cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_AMT_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_PLCY_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DS'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_DTL_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
												 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end as [DIRECT_COV_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as  [DIRECT_MSTR_PLCY_SD_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_MSTR_PLCY_CD],
				  '-9999' as [RI_PLCY_CD],
				  '-9999' as [RI_SECT_CD],
				  '-9999' as [RI_ATTCH_SQ],
				  TRX.CURRENCY_CODE as [ORIG_CURR],
				  1 as [OUTSNG_PAYMNT], --cast('508678' as varchar(10))
				  '-9999' as [OUTSNG_TYP],
				  '-9999' as [FGU_AMT],
				  CMT.EDWMovementTypeCode as [CLM_MVMT_TYP2],
				  cast('DRC' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [STAT_HDR_SQ],
				  cast('DRC' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [STAT_SEC_SQ],
				  PROCESSED_DATE_EDW as [PAYMNT_DT],
				  ADD_DATE_EDW as [ENTRY_DT],
				  PROCESSED_DATE_EDW as [CLM_DT_PIAD_FROM],
				  PROCESSED_DATE_EDW as [CLM_DT_PAID_TO],
				  PROCESSED_DATE_EDW as [RPTNG_DT],
				  PROCESSED_DATE_EDW as [POSTNG_DT],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [TRANS_DT],
				  CASE WHEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) <> 0  THEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) ELSE  0 END as [TRANS_AMT],
				  CASE WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN CAST(TRX.ORIGINALCURRENCY as DECIMAL(38,15)) ELSE CAST(0 as DECIMAL(38,15)) END as [MVMT_AMT],
				  CASE WHEN cast(TRX.AMOUNTRECOVERED as decimal(38, 15)) <> 0  THEN cast(TRX.AMOUNTRECOVERED as decimal(38, 15)) ELSE  cast(TRX.AMOUNTPAID as decimal(38, 15)) END as [TRANS_AMT_USD],
				  CASE WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND  CAST(TRX.AMOUNTPAID as DECIMAL(38,15))<>0 THEN CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15))=0 THEN CAST(TRX.AMOUNTRECOVERED as DECIMAL(38,15)) ELSE CAST(0 as DECIMAL(38,15)) END as [MVMT_AMT_USD],
				  1 as [AUTH_STS],
				  '-9999' as [OS_STS],
				  TRX.payee_id_edw as [PAYEE_CD],
				  UPPER(ISNULL('DRW_' + RTRIM(LTRIM(TRX.DATAENTRYID)),'-9999')) as [CLM_USR_CD],
				  '0' as [AMT_RETAINED_FLAG], --cast('28598837' as varchar(10))
				  SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 1, 4) + 'M' + SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 5, 2)  as [Genius_TRANS_DT],
				  TRX.APPROVALID_EDW as [CLM_PMT_AUTH],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [CLM_PMT_AUTH_DATE],
				  cast('00:00:00' as varchar(255)) as [CLM_PMT_AUTH_TIME],
				  cast(ASLOB as varchar(10)) as [CLM_TXN_ASLOB],
				  cast(EXCHANGERATE as decimal(38, 15)) as [ClaimTransactionFXRate],
				  case when CARRIER_ABBREV = 'AWAU' then
				  case 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
							else '0'
						end
				  when CARRIER_ABBREV = 'AWNAC' then
						case
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
							else '0'
						end
				  when CARRIER_ABBREV = 'AWRE' then
						case
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
							else '0'
						end
				  when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
						case
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
							else '0'
						end
				  when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
						case
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
							when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
							else '0'
						end
				  when CARRIER_ABBREV = 'AWAE' THEN '0.85'
				  else '0'
				  end as [ICP],
				  case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end as [ICPFlag],
				  CLM.Policy_number as [policycode],
				  1 as [loaded_by_sub_query],
				  null as [clm100_class],
				  0 as [riskgp],
				  PROCESSED_DATE as [transaction_date],
				  CAST(HASHBYTES('MD5',cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(30))) AS VARCHAR(100)) as [hash_byte_audit_number],
				  cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(30)) as [concatenated_audit_string],
				  null as [audit_number],
				   TRX.CURRENCY_CODE as [reporting_currency_code_1],
				  null as [reporting_currency_code_2],
				  CASE WHEN cast(ORIG_CURR.BE_ID as varchar(30)) = 'USD' THEN 1 ELSE cast(EXCHANGERATE as decimal(38, 15)) END as [reporting_currency_rate_1],
				  null as [reporting_currency_rate_2],
				  null as [override_currency_flag],
				  @source_key as [source_key],
				  '' as [REINSDESIGNATIONCODE1],
				  '' as [REINSDESIGNATIONCODE2],
				  null as [edw_audit_number],
				  '-9999' as [settlement_currency_code],
				  PROCESSED_DATE_EDW as [PostingDate],
				  cast(ISNULL(TRANSACTIONTYPE,'Uncoded') as VARCHAR(100)) as TRANSACTIONTYPE,
				  cast('' as varchar(10)) as EDW_TRAN_CHECK,
				  cast( LTRIM(RTRIM(RESERVECATEGORY))  as varchar(2000)) as TRANSACTION_NOTE,
				  cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)) as TRANSACTION_REF,
				  cast('508699' as varchar(10)) as RI_ATTACHMENT_SEQUENCE,
				  cast(TRX.CARRIER AS VARCHAR(50)) as TRANSACTION_INS_CD,
				  CAST(TRX.FINPRODGRP as VARCHAR(25)) as FINPRODGROUP,
				  CAST(TRX.RESERVEGROUP as VARCHAR(50)) as RESERVEGROUP,
				  CAST(TRX.COVERAGE as VARCHAR(50)) as COVERAGE,
				  cast(INVOICE_NUMBER as VARCHAR(35)) as INVOICE_NUMBER,
				  cast(MEDICAL_1099 as VARCHAR(2)) as MEDICAL_1099,
				  cast(ATTORNEY_1099 as VARCHAR(2)) as ATTORNEY_1099,
				  cast(CLAIMANT_OTHER_INCOME_1099 as VARCHAR(2)) as CLAIMANT_OTHER_INCOME_1099,
				  cast(PAYMENTMETHOD as VARCHAR(25)) as PAYMENTMETHOD,
				  isnull(PAYMENTDELIVERYTYPE,'Uncoded') as  PAYMENTDELIVERYTYPE,
				  cast(CASE WHEN CAST(AMOUNTRECOVERED as MONEY)<>0 THEN 'RECOVERED' ELSE 'PAID' END as VARCHAR(10)) as REC_PAY_FLAG,
				  PAYMENT_COMMENT,
				  TRX.ROUTING_NUMBER,
				  TRX.ACCOUNT_NUMBER, 
				  TRX.STANDARD_ENTRY_CLASS_CODE

			FROM
				  src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS TRX INNER JOIN
				  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ADD_DATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON TRX.PROCESSED_DATE_EDW=PROCESS_DATE.DAY_CODE collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CURR ON TRX.CURRENCY_CODE=ORIG_CURR.OLD_ORIG_CURR_CD collate database_default AND ORIG_CURR.END_DATE='12/31/9999' INNER JOIN
				  DM_DataStandard.Dragon.ClaimMovementType CMT on CMT.DragonMovementTypeCode = TRX.RESERVECATEGORY_EDW
			where TRX.PROCESSED_DATE >= @stagingdate
	
			-- CLAIM RESERVES

			INSERT INTO EDW_STAGING.dragon.tds_claims (
				   [CLM_CD]
				  ,[SEC_CD]
				  ,[CLM_TRN_HDR_CD]
				  ,[CLM_TRN_AMT_CD]
				  ,[DIRECT_PLCY_CD]
				  ,[DIRECT_SECT_CD]
				  ,[DIRECT_SECT_DTL_CD]
				  ,[DIRECT_COV_CD]
				  ,[DIRECT_MSTR_PLCY_SD_CD]
				  ,[DIRECT_MSTR_PLCY_CD]
				  ,[RI_PLCY_CD]
				  ,[RI_SECT_CD]
				  ,[RI_ATTCH_SQ]
				  ,[ORIG_CURR]
				  ,[OUTSNG_PAYMNT]
				  ,[OUTSNG_TYP]
				  ,[FGU_AMT]
				  ,[CLM_MVMT_TYP2]
				  ,[STAT_HDR_SQ]
				  ,[STAT_SEC_SQ]
				  ,[PAYMNT_DT]
				  ,[ENTRY_DT]
				  ,[CLM_DT_PIAD_FROM]
				  ,[CLM_DT_PAID_TO]
				  ,[RPTNG_DT]
				  ,[POSTNG_DT]
				  ,[TRANS_DT]
				  ,[TRANS_AMT]
				  ,[MVMT_AMT]
				  ,[TRANS_AMT_USD]
				  ,[MVMT_AMT_USD]
				  ,[AUTH_STS]
				  ,[OS_STS]
				  ,[PAYEE_CD]
				  ,[CLM_USR_CD]
				  ,[AMT_RETAINED_FLAG]
				  ,[Genius_TRANS_DT]
				  ,[CLM_PMT_AUTH]
				  ,[CLM_PMT_AUTH_DATE]
				  ,[CLM_PMT_AUTH_TIME]
				  ,[CLM_TXN_ASLOB]
				  ,[ClaimTransactionFXRate]
				  ,[ICP]
				  ,[ICPFlag]
				  ,[policycode]
				  ,[loaded_by_sub_query]
				  ,[clm100_class]
				  ,[riskgp]
				  ,[transaction_date]
				  ,[hash_byte_audit_number]
				  ,[concatenated_audit_string]
				  ,[audit_number]
				  ,[reporting_currency_code_1]
				  ,[reporting_currency_code_2]
				  ,[reporting_currency_rate_1]
				  ,[reporting_currency_rate_2]
				  ,[override_currency_flag]
				  ,[source_key]
				  ,[REINSDESIGNATIONCODE1]
				  ,[REINSDESIGNATIONCODE2]
				  ,[edw_audit_number]
				  ,[settlement_currency_code]
				  ,[PostingDate]
				  ,TRANSACTIONTYPE
				  ,EDW_TRAN_CHECK
				  ,TRANSACTION_NOTE
				  ,TRANSACTION_REF
				  ,RI_ATTACHMENT_SEQUENCE
				  ,TRANSACTION_INS_CD
				  ,FINPRODGROUP	
				  ,RESERVEGROUP	
				  ,COVERAGE	
				  ,INVOICE_NUMBER	
				  ,MEDICAL_1099	
				  ,ATTORNEY_1099	
				  ,CLAIMANT_OTHER_INCOME_1099	
				  ,PAYMENTMETHOD
				  ,PAYMENTDELIVERYTYPE
				  ,REC_PAY_FLAG
				  ,PAYMENT_COMMENT
				  ,ROUTING_NUMBER
				  ,ACCOUNT_NUMBER					
				  ,STANDARD_ENTRY_CLASS_CODE
	  )
		SELECT		
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [CLM_CD],
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [SEC_CD],
				  cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_HDR_CD],
				  cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_AMT_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_PLCY_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DS'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_DTL_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
												 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end as [DIRECT_COV_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as  [DIRECT_MSTR_PLCY_SD_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_MSTR_PLCY_CD],
				  '-9999' as [RI_PLCY_CD],
				  '-9999' as [RI_SECT_CD],
				  '-9999' as [RI_ATTCH_SQ],
				  TRX.CURRENCY_CODE as [ORIG_CURR],
				  0 as [OUTSNG_PAYMNT], 
				  1 as [OUTSNG_TYP],
				  '-9999' as [FGU_AMT],
				  CMT.EDWMovementTypeCode as [CLM_MVMT_TYP2],
				  cast(null as varchar(255)) as [STAT_HDR_SQ],
				  cast(null as varchar(255)) as [STAT_SEC_SQ],
				  PROCESSED_DATE_EDW as [PAYMNT_DT],
				  ADD_DATE_EDW as [ENTRY_DT],
				  PROCESSED_DATE_EDW as [CLM_DT_PIAD_FROM],
				  PROCESSED_DATE_EDW as [CLM_DT_PAID_TO],
				  PROCESSED_DATE_EDW as [RPTNG_DT],
				  PROCESSED_DATE_EDW as [POSTNG_DT],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [TRANS_DT],
				  cast(ORIGINALCURRENCY as decimal(38, 15)) as [TRANS_AMT],
				  cast(ORIGINALCURRENCY as decimal(38, 15)) as [MVMT_AMT],
				  cast(AMOUNT as decimal(38, 15)) as [TRANS_AMT_USD],
				  cast(AMOUNT as decimal(38, 15)) as [MVMT_AMT_USD],
				  1 as [AUTH_STS],
				  1 as [OS_STS],
				  '-9999' as [PAYEE_CD],
				  UPPER(ISNULL('DRW_' + RTRIM(LTRIM(TRX.DATAENTRYID)),'-9999')) as [CLM_USR_CD],
				  '0' as [AMT_RETAINED_FLAG],
				  SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 1, 4) + 'M' + SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 5, 2)  as [Genius_TRANS_DT],
				  TRX.APPROVALID_EDW as [CLM_PMT_AUTH],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [CLM_PMT_AUTH_DATE],
				  cast('00:00:00' as varchar(255)) as [CLM_PMT_AUTH_TIME],
				  cast(ASLOB as varchar(10)) as [CLM_TXN_ASLOB],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN   
					CAST(trx.EXCHANGERATE as decimal(38, 15)) 
				  ELSE 
					CAST(RT1.ExchangeRate as decimal(38, 15)) END as [ClaimTransactionFXRate],
				  case when CARRIER_ABBREV = 'AWAU' then
				  case 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
					else '0'
				   end
				  when CARRIER_ABBREV = 'AWNAC' then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV = 'AWRE' then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV = 'AWAE' THEN '0.85'
				  else '0' end as [ICP],
				  case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end as [ICPFlag],
				  CLM.Policy_number as [policycode],
				  1 as [loaded_by_sub_query],
				  null as [clm100_class],
				  0 as [riskgp],
				  PROCESSED_DATE as [transaction_date],
				  CAST(HASHBYTES('MD5',cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(30))) AS VARCHAR(100)) as [hash_byte_audit_number],
				  cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(30)) as [concatenated_audit_string],
				  null as [audit_number],
				   TRX.CURRENCY_CODE as [reporting_currency_code_1],
				  null as [reporting_currency_code_2],
				  CASE WHEN cast(ORIG_CURR.BE_ID as varchar(30)) = 'USD' THEN 1 ELSE cast(TRX.EXCHANGERATE as decimal(38, 15)) END as [reporting_currency_rate_1],
				  null as [reporting_currency_rate_2],
				  null as [override_currency_flag],
				  @source_key as [source_key],
				  '' as [REINSDESIGNATIONCODE1],
				  '' as [REINSDESIGNATIONCODE2],
				  null as [edw_audit_number],
				  '-9999' as [settlement_currency_code],
				  PROCESSED_DATE as [PostingDate],
				  TRANSACTIONTYPE               = 'Darwin reserve transaction',
				  EDW_TRAN_CHECK                = cast('' as varchar(10)),
				  TRANSACTION_NOTE         = cast( LTRIM(RTRIM(RESERVECATEGORY))  as varchar(2000)),
				  TRANSACTION_REF = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)),
				  cast('508699' as varchar(10)) as RI_ATTACHMENT_SEQUENCE,
				  cast(TRX.CARRIER AS VARCHAR(50)) as TRANSACTION_INS_CD,
				  CAST(TRX.FINPRODGRP as VARCHAR(25)) as FINPRODGROUP,
				  CAST(TRX.RESERVEGROUP as VARCHAR(50)) as RESERVEGROUP,
				  CAST(TRX.COVERAGE as VARCHAR(50)) as COVERAGE,
				  '' as INVOICE_NUMBER, 
				  '' as MEDICAL_1099, 
				  '' as ATTORNEY_1099, 
				  '' as CLAIMANT_OTHER_INCOME_1099, 
				  '' as PAYMENTMETHOD, 
				  '' as  PAYMENTDELIVERYTYPE,
				  '' as REC_PAY_FLAG,
				  '' as PAYMENT_COMMENT,
				  '' as ROUTING_NUMBER,
				  '' as ACCOUNT_NUMBER,
				  '' as STANDARD_ENTRY_CLASS_CODE
			FROM
				src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES TRX INNER JOIN
				src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID LEFT OUTER  JOIN
				(SELECT CLAIMANT_ID,CLAIM_ID,CURRENCY_CODE  FROM src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES  
				GROUP BY CLAIMANT_ID,CLAIM_ID,CURRENCY_CODE  ) RSRV ON CLM.CLAIM_ID=RSRV.CLAIM_ID AND CLM.CLAIMANT_ID=RSRV.CLAIMANT_ID AND RSRV.CLAIM_ID=TRX.CLAIM_ID AND RSRV.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ADD_DATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON TRX.PROCESSED_DATE_EDW=PROCESS_DATE.DAY_CODE collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999'  INNER JOIN
				EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CURR ON ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE)=ORIG_CURR.OLD_ORIG_CURR_CD collate database_default AND ORIG_CURR.END_DATE='12/31/9999'
				INNER JOIN DM_DataStandard.Dragon.ClaimMovementType CMT on CMT.DragonMovementTypeCode = TRX.RESERVECATEGORY_EDW		  
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = trx.CURRENCY_CODE
					AND RTOCUSD.JoinMonth = convert(varchar(4),year(TRX.CONVERSIONDATE)) + '/' + case when month(TRX.CONVERSIONDATE) < 10 then '0' else '' end + convert(varchar(2),month(TRX.CONVERSIONDATE))
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = RSRV.CURRENCY_CODE
					AND RT1.JoinMonth = convert(varchar(4),year(TRX.CONVERSIONDATE)) + '/' + case when month(TRX.CONVERSIONDATE) < 10 then '0' else '' end + convert(varchar(2),month(TRX.CONVERSIONDATE))
			where TRX.PROCESSED_DATE >= @stagingdate


			INSERT INTO EDW_STAGING.dragon.tds_claims (
				   [CLM_CD]
				  ,[SEC_CD]
				  ,[CLM_TRN_HDR_CD]
				  ,[CLM_TRN_AMT_CD]
				  ,[DIRECT_PLCY_CD]
				  ,[DIRECT_SECT_CD]
				  ,[DIRECT_SECT_DTL_CD]
				  ,[DIRECT_COV_CD]
				  ,[DIRECT_MSTR_PLCY_SD_CD]
				  ,[DIRECT_MSTR_PLCY_CD]
				  ,[RI_PLCY_CD]
				  ,[RI_SECT_CD]
				  ,[RI_ATTCH_SQ]
				  ,[ORIG_CURR]
				  ,[OUTSNG_PAYMNT]
				  ,[OUTSNG_TYP]
				  ,[FGU_AMT]
				  ,[CLM_MVMT_TYP2]
				  ,[STAT_HDR_SQ]
				  ,[STAT_SEC_SQ]
				  ,[PAYMNT_DT]
				  ,[ENTRY_DT]
				  ,[CLM_DT_PIAD_FROM]
				  ,[CLM_DT_PAID_TO]
				  ,[RPTNG_DT]
				  ,[POSTNG_DT]
				  ,[TRANS_DT]
				  ,[TRANS_AMT]
				  ,[MVMT_AMT]
				  ,[TRANS_AMT_USD]
				  ,[MVMT_AMT_USD]
				  ,[AUTH_STS]
				  ,[OS_STS]
				  ,[PAYEE_CD]
				  ,[CLM_USR_CD]
				  ,[AMT_RETAINED_FLAG]
				  ,[Genius_TRANS_DT]
				  ,[CLM_PMT_AUTH]
				  ,[CLM_PMT_AUTH_DATE]
				  ,[CLM_PMT_AUTH_TIME]
				  ,[CLM_TXN_ASLOB]
				  ,[ClaimTransactionFXRate]
				  ,[ICP]
				  ,[ICPFlag]
				  ,[policycode]
				  ,[loaded_by_sub_query]
				  ,[clm100_class]
				  ,[riskgp]
				  ,[transaction_date]
				  ,[hash_byte_audit_number]
				  ,[concatenated_audit_string]
				  ,[audit_number]
				  ,[reporting_currency_code_1]
				  ,[reporting_currency_code_2]
				  ,[reporting_currency_rate_1]
				  ,[reporting_currency_rate_2]
				  ,[override_currency_flag]
				  ,[source_key]
				  ,[REINSDESIGNATIONCODE1]
				  ,[REINSDESIGNATIONCODE2]
				  ,[edw_audit_number]
				  ,[settlement_currency_code]
				  ,[PostingDate]
				  ,TRANSACTIONTYPE
				  ,EDW_TRAN_CHECK
				  ,TRANSACTION_NOTE
				  ,TRANSACTION_REF
				  ,RI_ATTACHMENT_SEQUENCE
				  ,TRANSACTION_INS_CD
				  ,FINPRODGROUP	
				  ,RESERVEGROUP	
				  ,COVERAGE	
				  ,INVOICE_NUMBER	
				  ,MEDICAL_1099	
				  ,ATTORNEY_1099	
				  ,CLAIMANT_OTHER_INCOME_1099	
				  ,PAYMENTMETHOD
				  ,PAYMENTDELIVERYTYPE
				  ,REC_PAY_FLAG
				  ,PAYMENT_COMMENT
				  ,ROUTING_NUMBER
				  ,ACCOUNT_NUMBER					
				  ,STANDARD_ENTRY_CLASS_CODE
	  )
			SELECT  
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [CLM_CD],
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [SEC_CD],
				  cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_HDR_CD],
				  cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) as [CLM_TRN_AMT_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_PLCY_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DS'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DS'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as [DIRECT_SECT_DTL_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
												 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end as [DIRECT_COV_CD],
				  case when CLM.SUBID_EDW like 'DCLM-%' then cast('DSD'+ substring(CLM.SUBID_EDW,2,17) as varchar(20)) else 
												 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE as varchar(20)) ELSE 
												 cast('DSD'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE as varchar(20)) end end as  [DIRECT_MSTR_PLCY_SD_CD],
				  cast(case when CLM.SUBID_EDW like 'DCLM-%' then CLM.SUBID_EDW else 'D'+ cast(CLM.subid_EDW as varchar(10)) end as varchar(20)) as [DIRECT_MSTR_PLCY_CD],
				  '-9999' as [RI_PLCY_CD],
				  '-9999' as [RI_SECT_CD],
				  '-9999' as [RI_ATTCH_SQ],
				  ORIG_CURR.ORIG_CURR_CD as [ORIG_CURR],
				  0 as [OUTSNG_PAYMNT], 
				  1 as [OUTSNG_TYP],
				  '-9999' as [FGU_AMT],
				  CMT.EDWMovementTypeCode as [CLM_MVMT_TYP2], 
				  cast(null as varchar(255)) as [STAT_HDR_SQ],
				  cast(null as varchar(255)) as [STAT_SEC_SQ],
				  PROCESSED_DATE_EDW as [PAYMNT_DT],
				  ADD_DATE_EDW as [ENTRY_DT],
				  PROCESSED_DATE_EDW as [CLM_DT_PIAD_FROM],
				  PROCESSED_DATE_EDW as [CLM_DT_PAID_TO],
				  PROCESSED_DATE_EDW as [RPTNG_DT],
				  PROCESSED_DATE_EDW as [POSTNG_DT],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [TRANS_DT],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN 
				     CASE WHEN  cast(TRX.AMOUNTPAID as decimal(38, 15)) <>0 THEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) * -1 ELSE 0 END
				  ELSE --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				     CASE WHEN  cast(TRX.AMOUNTPAID as decimal(38, 15)) <>0 THEN
					 round(CAST((CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)  * -1
				  ELSE 0 END END as [TRANS_AMT],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				     CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) <>0 THEN CAST(TRX.ORIGINALCURRENCY as DECIMAL(38,15))  ELSE CAST(0 as DECIMAL(38,15)) END
				  ELSE 
				  CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) <>0 THEN				  
					round(CAST((CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
				  ELSE CAST(0 as DECIMAL(38,15))  END END  * -1 as [MVMT_AMT],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  
					CAST(TRX.AMOUNTPAID as decimal(38, 15)) 
				  ELSE 
				    round(CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate)   *  cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
				  END * -1 as [TRANS_AMT_USD],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				       CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN CAST(TRX.AMOUNTPAID as DECIMAL(38,15))  ELSE CAST(0 as DECIMAL(38,15)) END 
					   ELSE 
					    CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN 
						  
				        round(CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate)   *  cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
						  ELSE CAST(0 as DECIMAL(38,15)) END  
						  END
					    * -1 as [MVMT_AMT_USD],
				  1 as [AUTH_STS],
				  1 as [OS_STS],
				  '-9999' as [PAYEE_CD],
				  trx.APPROVALID_EDW as [CLM_USR_CD],
				  '0' as [AMT_RETAINED_FLAG],
				  SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 1, 4) + 'M' + SUBSTRING(CONVERT(VARCHAR(40), PROCESSED_DATE, 112), 5, 2)  as [Genius_TRANS_DT],
				  TRX.APPROVALID_EDW as [CLM_PMT_AUTH],
				  CONVERT(varchar, TRX.PROCESSED_DATE, 101) as [CLM_PMT_AUTH_DATE],
				  cast('00:00:00' as varchar(255)) as [CLM_PMT_AUTH_TIME],
				  cast(ASLOB as varchar(10)) as [CLM_TXN_ASLOB],
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN   
					CAST(trx.EXCHANGERATE as decimal(38, 15)) 
				  ELSE 
					CAST(RT1.ExchangeRate as decimal(38, 15)) END as [ClaimTransactionFXRate],
				  case when CARRIER_ABBREV = 'AWAU' then
				  case 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
					else '0'
				   end
				  when CARRIER_ABBREV = 'AWNAC' then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV = 'AWRE' then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
				  case
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
					when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
					else '0'
				  end
				  when CARRIER_ABBREV = 'AWAE' THEN '0.85'
				  else '0' end as [ICP],
				  case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end as [ICPFlag],
				  CLM.Policy_number as [policycode],
				  1 as [loaded_by_sub_query],
				  null as [clm100_class],
				  0 as [riskgp],
				  PROCESSED_DATE as [transaction_date],
				  CAST(HASHBYTES('MD5',cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(30))) AS VARCHAR(100)) as [hash_byte_audit_number],
				  cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(30)) as [concatenated_audit_string],	
				  null as [audit_number],
				  TRX.CURRENCY_CODE as [reporting_currency_code_1],
				  null as [reporting_currency_code_2],
				  CASE WHEN cast(ORIG_CURR.BE_ID as varchar(30)) = 'USD' THEN 1 ELSE cast(TRX.EXCHANGERATE as decimal(38, 15)) END as [reporting_currency_rate_1],
				  null as [reporting_currency_rate_2],
				  null as [override_currency_flag],
				  @source_key as [source_key],
				  '' as [REINSDESIGNATIONCODE1],
				  '' as [REINSDESIGNATIONCODE2],
				  null as [edw_audit_number],
				  '-9999' as [settlement_currency_code],
				  --cast(PROCESS_DATE.BE_ID as varchar(10)) as [PostingDate],
				  PROCESSED_DATE_EDW as [PostingDate],
				  TRANSACTIONTYPE               = 'Darwin reserve transaction',
				  EDW_TRAN_CHECK                = cast('' as varchar(10)),
				  TRANSACTION_NOTE         = cast( LTRIM(RTRIM(RESERVECATEGORY))  as varchar(2000)),
				  TRANSACTION_REF = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)),
				  cast('508699' as varchar(10)) as RI_ATTACHMENT_SEQUENCE,
				  cast(TRX.CARRIER AS VARCHAR(50)) as TRANSACTION_INS_CD,
				  CAST(TRX.FINPRODGRP as VARCHAR(25)) as FINPRODGROUP,
				  CAST(TRX.RESERVEGROUP as VARCHAR(50)) as RESERVEGROUP,
				  CAST(TRX.COVERAGE as VARCHAR(50)) as COVERAGE,
				  '' as INVOICE_NUMBER, 
				  '' as MEDICAL_1099, 
				  '' as ATTORNEY_1099, 
				  '' as CLAIMANT_OTHER_INCOME_1099, 
				  '' as PAYMENTMETHOD, 
				  '' as  PAYMENTDELIVERYTYPE,
				  '' as REC_PAY_FLAG,
				  '' as PAYMENT_COMMENT,
				  '' as ROUTING_NUMBER,
				  '' as ACCOUNT_NUMBER,
				  '' as STANDARD_ENTRY_CLASS_CODE
			FROM
				src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS TRX INNER JOIN
				src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID LEFT OUTER  JOIN
				(SELECT CLAIMANT_ID,CLAIM_ID,CURRENCY_CODE  FROM src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES  
				GROUP BY CLAIMANT_ID,CLAIM_ID,CURRENCY_CODE  ) RSRV ON CLM.CLAIM_ID=RSRV.CLAIM_ID AND CLM.CLAIMANT_ID=RSRV.CLAIMANT_ID AND RSRV.CLAIM_ID=TRX.CLAIM_ID AND RSRV.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ADD_DATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON TRX.PROCESSED_DATE_EDW=PROCESS_DATE.DAY_CODE collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999'  INNER JOIN
				EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CURR ON ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE)=ORIG_CURR.OLD_ORIG_CURR_CD collate database_default AND ORIG_CURR.END_DATE='12/31/9999'	  
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
				ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = trx.CURRENCY_CODE
				AND RTOCUSD.JoinMonth = convert(varchar(4),year(TRX.CONVERSIONDATE)) + '/' + case when month(TRX.CONVERSIONDATE) < 10 then '0' else '' end + convert(varchar(2),month(TRX.CONVERSIONDATE))
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
				ON RT1.ISOCode COLLATE DATABASE_DEFAULT     = RSRV.CURRENCY_CODE
				AND RT1.JoinMonth = convert(varchar(4),year(TRX.CONVERSIONDATE)) + '/' + case when month(TRX.CONVERSIONDATE) < 10 then '0' else '' end + convert(varchar(2),month(TRX.CONVERSIONDATE))
				INNER JOIN DM_DataStandard.Dragon.ClaimMovementType CMT on CMT.DragonMovementTypeCode = TRX.RESERVECATEGORY_EDW			  
			where TRX.PROCESSED_DATE >= @stagingdate

			INSERT INTO EDW_STAGING.dragon.tds_claims (
				   [CLM_CD]
				  ,[SEC_CD]
				  ,[CLM_TRN_HDR_CD]
				  ,[CLM_TRN_AMT_CD]
				  ,[DIRECT_PLCY_CD]
				  ,[DIRECT_SECT_CD]
				  ,[DIRECT_SECT_DTL_CD]
				  ,[DIRECT_COV_CD]
				  ,[DIRECT_MSTR_PLCY_CD]
				  ,[DIRECT_MSTR_PLCY_SD_CD]
				  ,[RI_PLCY_CD]
				  ,[RI_SECT_CD]
				  ,[RI_ATTCH_SQ]
				  ,[ORIG_CURR]
				  ,[OUTSNG_PAYMNT]
				  ,[OUTSNG_TYP]
				  ,[FGU_AMT]
				  ,[CLM_MVMT_TYP2]
				  ,[STAT_HDR_SQ]
				  ,[STAT_SEC_SQ]
				  ,[PAYMNT_DT]
				  ,[ENTRY_DT]
				  ,[CLM_DT_PIAD_FROM]
				  ,[CLM_DT_PAID_TO]
				  ,[RPTNG_DT]
				  ,[POSTNG_DT]
				  ,[TRANS_DT]
				  ,[TRANS_AMT]
				  ,[MVMT_AMT]
				  ,[TRANS_AMT_USD]
				  ,[MVMT_AMT_USD]
				  ,[AUTH_STS]
				  ,[OS_STS]
				  ,[PAYEE_CD]
				  ,[CLM_USR_CD]
				  ,[AMT_RETAINED_FLAG]
				  ,[Genius_TRANS_DT]
				  ,[CLM_PMT_AUTH]
				  ,[CLM_PMT_AUTH_DATE]
				  ,[CLM_PMT_AUTH_TIME]
				  ,[CLM_TXN_ASLOB]
				  ,[ClaimTransactionFXRate]
				  ,[ICP]
				  ,[ICPFlag]
				  ,[policycode]
				  ,[loaded_by_sub_query]
				  ,[clm100_class]
				  ,[riskgp]
				  ,[transaction_date]
				  ,[hash_byte_audit_number]
				  ,[concatenated_audit_string]
				  ,[audit_number]
				  ,[reporting_currency_code_1]
				  ,[reporting_currency_code_2]
				  ,[reporting_currency_rate_1]
				  ,[reporting_currency_rate_2]
				  ,[override_currency_flag]
				  ,[source_key]
				  ,[REINSDESIGNATIONCODE1]
				  ,[REINSDESIGNATIONCODE2]
				  ,[edw_audit_number]
				  ,[settlement_currency_code]
				  ,[PostingDate]
				  ,TRANSACTIONTYPE
				  ,EDW_TRAN_CHECK
				  ,TRANSACTION_NOTE
				  ,TRANSACTION_REF
				  ,RI_ATTACHMENT_SEQUENCE
				  ,TRANSACTION_INS_CD
				  ,FINPRODGROUP	
				  ,RESERVEGROUP	
				  ,COVERAGE	
				  ,INVOICE_NUMBER	
				  ,MEDICAL_1099	
				  ,ATTORNEY_1099	
				  ,CLAIMANT_OTHER_INCOME_1099	
				  ,PAYMENTMETHOD
				  ,PAYMENTDELIVERYTYPE
				  ,REC_PAY_FLAG
				  ,PAYMENT_COMMENT
				  ,ROUTING_NUMBER
				  ,ACCOUNT_NUMBER					
				  ,STANDARD_ENTRY_CLASS_CODE
)
			SELECT  
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [CLM_CD],
				  'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as [SEC_CD],
				  tds_adj.CLM_TXN_HDR as [CLM_TRN_HDR_CD],
				  tds_adj.CLM_TXN_AMT as [CLM_TRN_AMT_CD],
				  tds_adj.Direct_Master_Policy as [DIRECT_PLCY_CD],
				  tds_adj.Direct_Master_Policy as [DIRECT_SECT_CD],
				  tds_adj.Direct_Master_Policy as [DIRECT_SECT_DTL_CD],
				  tds_adj.Direct_Master_Policy as [DIRECT_COV_CD],
				  tds_adj.Direct_Master_Policy as  [DIRECT_MSTR_PLCY_CD],
				  tds_adj.Direct_Master_Policy as  [DIRECT_MSTR_PLCY_SD_CD],
				  '-9999' as [RI_PLCY_CD],
				  '-9999' as [RI_SECT_CD],
				  '-9999' as [RI_ATTCH_SQ],
				  oc.orig_curr_cd as [ORIG_CURR],
				  1 as [OUTSNG_PAYMNT], --cast('508671' as varchar(10))
				  UPPER(LTRIM(RTRIM(got.ggn_outsng_paymt_cd))) as [OUTSNG_TYP],
				  UPPER(LTRIM(RTRIM(fgu.fgu_amt_cd))) as [FGU_AMT],
				  CMT.EDWMovementTypeCode as [CLM_MVMT_TYP2], 
				  tds_adj.STATSHEADERSEQ as [STAT_HDR_SQ],
				  tds_adj.STATSSECTIONSEQ as [STAT_SEC_SQ],
				  TRX_DATE.DAY_CODE as [PAYMNT_DT],
				  TRX_DATE.DAY_CODE as [ENTRY_DT],
				  TRX_DATE.DAY_CODE as [CLM_DT_PIAD_FROM],
				  TRX_DATE.DAY_CODE as [CLM_DT_PAID_TO],
				  TRX_DATE.DAY_CODE as [RPTNG_DT],
				  TRX_DATE.DAY_CODE as [POSTNG_DT],
				  CONVERT(varchar, tds_adj.TRANSACTION_DATE, 101) as [TRANS_DT],
				  tds_adj.TRAN_AMT as [TRANS_AMT],
				  tds_adj.MVMT_AMT as [MVMT_AMT],
				  tds_adj.TRAN_AMT_USD as [TRANS_AMT_USD],
				  tds_adj.MVMT_AMT_USD as [MVMT_AMT_USD],
				  UPPER(LTRIM(RTRIM(aus.auth_status_cd))) as [AUTH_STS],
				  UPPER(LTRIM(RTRIM(os.OS_STATUS_cd))) as [OS_STS],
				  tds_adj.PAYEE as [PAYEE_CD],
				  tds_adj.CLAIM_USER as [CLM_USR_CD],
				  '0' as [AMT_RETAINED_FLAG],
				  SUBSTRING(CONVERT(VARCHAR(40), tds_adj.TRANSACTION_DATE, 112), 1, 4) + 'M' + SUBSTRING(CONVERT(VARCHAR(40), tds_adj.TRANSACTION_DATE, 112), 5, 2)  as [Genius_TRANS_DT],
				  tds_adj.CLAIM_PAYMENT_AUTHORISER as [CLM_PMT_AUTH],
				  CONVERT(varchar, tds_adj.PAYMENT_AUTH_DATE, 101)  as [CLM_PMT_AUTH_DATE],
				  tds_adj.PAYMENT_AUTH_TIME as [CLM_PMT_AUTH_TIME],
				  tds_adj.CLM_TXN_ASLOB as [CLM_TXN_ASLOB],
				  tds_adj.CLAIMTRANSACTIONFXRATE as [ClaimTransactionFXRate],
				  tds_adj.TRANSACTIONICP as [ICP],
				  tds_adj.TRANSACTIONICPFLAG as [ICPFlag],
				  CLM.Policy_number as [policycode],
				  1 as [loaded_by_sub_query],
				  null as [clm100_class],
				  0 as [riskgp],
				  tds_adj.TRANSACTION_DATE as [transaction_date],
				  CAST(HASHBYTES('MD5',cast(
					CASE when transactiontype = 'Darwin reserve transaction' 
						THEN CASE WHEN TRANSACTION_NOTE = 'Reserve adjustment transaction' THEN 'DCRA' ELSE 'DCR' END
					ELSE 'DCP' END 
					+ CAST(tds_adj.CLM_TXN_HDR AS VARCHAR(25)) as varchar(30))) AS VARCHAR(100)) as [hash_byte_audit_number],
				  cast(CASE when transactiontype = 'Darwin reserve transaction' 
						THEN CASE WHEN TRANSACTION_NOTE = 'Reserve adjustment transaction' THEN 'DCRA' ELSE 'DCR' END
					ELSE 'DCP' END  + CAST(tds_adj.CLM_TXN_HDR AS VARCHAR(25)) as varchar(30)) as [concatenated_audit_string],	
				  null as [audit_number],
				  oc.orig_curr_cd as [reporting_currency_code_1],
				  null as [reporting_currency_code_2],
				  CASE WHEN cast(tds_adj.ORIG_ORIGINAL_CURRENCY as varchar(30)) = 'USD' THEN 1 ELSE cast(tds_adj.CLAIMTRANSACTIONFXRATE as decimal(38, 15)) END as [reporting_currency_rate_1],
				  null as [reporting_currency_rate_2],
				  null as [override_currency_flag],
				  @source_key as [source_key],
				  '' as [REINSDESIGNATIONCODE1],
				  '' as [REINSDESIGNATIONCODE2],
				  null as [edw_audit_number],
				  '-9999' as [settlement_currency_code],
				  tds_adj.POSTING_DAY as [PostingDate],
				  tds_adj.TRANSACTIONTYPE as TRANSACTIONTYPE,
				  tds_adj.EDW_TRAN_CHECK as EDW_TRAN_CHECK,
				  tds_adj.TRANSACTION_NOTE as TRANSACTION_NOTE,
				  tds_adj.TRANSACTION_REF,
				  tds_adj.RI_ATTACHMENT_SEQUENCE,
				  tds_adj.TRANSACTION_INS_CD,
				  tds_adj.FINPRODGRP,
				  tds_adj.RESERVEGROUP,
				  tds_adj.COVERAGE,
				  tds_adj.INVOICE_NUMBER, 
				  tds_adj.MEDICAL_1099, 
				  tds_adj.ATTORNEY_1099, 
				  tds_adj.CLAIMANT_OTHER_INCOME_1099, 
				  tds_adj.PAYMENTMETHOD, 
				  tds_adj.PAYMENTDELIVERYTYPE,
				  tds_adj.REC_PAY_FLAG,				  
				  tds_adj.PAYMENT_COMMENT,
				  tds_adj.ROUTING_NUMBER,
				  tds_adj.ACCOUNT_NUMBER,
				  tds_adj.STANDARD_ENTRY_CLASS_CODE
			  FROM EDW_Staging.dbo.TDS_CLAIM_DRW_ADJUSTMENTS tds_adj
			  inner join src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM on tds_adj.CLAIM_SECTION = cast('D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) as varchar(20)) 
			  inner join [EDW_PREPROD].[cognos].[att_orig_curr] oc on orig_original_currency = oc.old_be_id
			  INNER JOIN DM_DataStandard.Dragon.ClaimMovementType CMT on CMT.DragonMovementTypeCode = tds_adj.claim_mvmt_type_2
			  INNER JOIN EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON tds_adj.TRANSACTION_DATE_DAY=TRX_DATE.BE_ID collate database_default AND TRX_DATE.END_DATE='12/31/9999' 
			  INNER JOIN EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON tds_adj.TRANSACTION_DATE_DAY=PROCESS_DATE.BE_ID collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999' 
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON tds_adj.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  inner join EDW_PREPROD.[cognos].[att_fgu_amount] fgu on fgu.old_be_id = tds_adj.FGU_AMOUNT collate database_default
			  inner join  EDW_PREPROD.[cognos].[att_ggn_outstanding_type] got on got.old_be_id = tds_adj.GGN_OUTSTANDING_TYPE collate database_default
			  inner join EDW_PREPROD.[cognos].[att_OS_STATUS] os on os.old_be_id = tds_adj.OS_STATUS collate database_default
			  inner join EDW_PREPROD.[cognos].[att_auth_status] aus on aus.old_be_id = tds_adj.AUTHORISATION_STATUS collate database_default
			  WHERE MT.K2PERIOD_OF_TIME >= @stagingdate


			--remove rows where trans and mvmt amt are 0
			DELETE FROM EDW_STAGING.dragon.tds_claims WHERE trans_amt = CAST(0 as DECIMAL(38,15)) and mvmt_amt = CAST(0 as DECIMAL(38,15))

			--- Set this flag below to mark transactions that are either deductible/recovery so they can be easily excluded from
			-- measures during the resultset build process

			UPDATE EDW_STAGING.dragon.tds_claims
			SET
				  EDW_TRAN_CHECK=CASE WHEN TRANSACTION_NOTE NOT IN ('Deductible - Defense','Deductible - Indemnity','Deductible - Medical')
				                       AND TRANSACTIONTYPE NOT IN ('Indemnity Deductible Recovery','Defense Deductible Recovery','Medical Deductible Recovery',
									                               'Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)',
																   'Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)') 
									   OR CLM_TRN_HDR_CD LIKE 'DCRA%' THEN '' ELSE 'DED/REC' END

			-- Transaction insured code update
			UPDATE TDS
			SET TRANSACTION_INS_CD='NUIC'
			FROM  EDW_STAGING.dragon.tds_claims TDS
			WHERE TRANSACTION_INS_CD='AWNAC'
		      
			UPDATE TDS
			SET TRANSACTION_INS_CD='DSI'
			FROM  EDW_STAGING.dragon.tds_claims TDS
			WHERE TRANSACTION_INS_CD='AWSLIC'

			UPDATE TDS
			SET TRANSACTION_INS_CD='DNA'
			FROM  EDW_STAGING.dragon.tds_claims TDS
			WHERE TRANSACTION_INS_CD='AWSIC'

			-- Fix subro/salvage records to the proper signage
			UPDATE TDS
			SET TRANS_AMT_USD=TRANS_AMT_USD * -1,
			    TRANS_AMT=TRANS_AMT * -1,
			    MVMT_AMT_USD=TRANS_AMT_USD * -1,
			    MVMT_AMT=TRANS_AMT * -1
			FROM  EDW_STAGING.dragon.tds_claims TDS
			WHERE TRANSACTIONTYPE IN ('Defense Subro/Salvage','Indemnity Subro/Salvage','LAE Subro/Salvage','Medical Subro/Salvage')
			AND EDW_TRAN_CHECK<>'DED/REC' 

			UPDATE TDS
			SET TRANS_AMT_USD=TRANS_AMT_USD * -1,
			    TRANS_AMT=TRANS_AMT * -1
			FROM EDW_STAGING.dragon.tds_claims TDS
			WHERE TRANSACTIONTYPE IN ('Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)',
			                          'Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)') 
			AND EDW_TRAN_CHECK='DED/REC' 

			UPDATE TDS
			SET CLM_TXN_ASLOB = RIGHT(CLM_TXN_ASLOB ,LEN(CLM_TXN_ASLOB) - 1)
			FROM  EDW_STAGING.dragon.tds_claims TDS
			WHERE LEFT(CLM_TXN_ASLOB , 1) = '0' AND CLM_TXN_ASLOB<>'0'

			UPDATE EDW_Staging.Dragon.TDS_Claims
			SET DIRECT_PLCY_CD = cts.MapTo
			FROM EDW_Staging.Dragon.TDS_Claims clm
				INNER JOIN SRC_DRW_DB.dbo.MAP_CLM_TXN_STATE cts
					ON cts.direct_mstr_plcy_oid = clm.DIRECT_COV_CD COLLATE DATABASE_DEFAULT
	
-- Begin Surety ICP logic as per Jim Paulhus  -- Gray added July 19, 2016
--drop table #tmpICP_Surety
 		SELECT DISTINCT 
			POL.SUBID,
			cast(Pol.SUBPOLICYNO + '/' + cast(POL.subid as varchar(10)) as varchar(255)) AS PolicyNumber
		INTO #tmpICP_Surety
		FROM 
			EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_POLICY Main INNER JOIN
			SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC Pol ON main.SUBID=Pol.SUBID
		WHERE
			SFAA_CODE IN
			('610','611','612','613','614','615','616','619','620','621','622','623','624','625','626',
			'627','628','629','630','631','632','633','634','635','636','637','639','640','641','642',
			'643','644','645','649','650','651','652','653','654','655','656','659','660','661','664',
			'665','666','667','668','669','670','671','672','673','674','675','676','677','678','679',
			'680','681','682','683','684','685','686','687','689','695','696')
			AND POL.SUBEFFDATE>='2016-01-01'
		
		UPDATE TDS
		SET	
			ICP='0'
		FROM
			EDW_STAGING.dragon.tds_claims TDS
			  inner join #tmpICP_Surety IcpFix ON TDS.TRANSACTION_REF=IcpFix.PolicyNumber COLLATE database_default
		WHERE TDS.TRANSACTION_INS_CD IN ('AWAU','NUIC','AWRE','DNA','DSI', 'CIC', 'CSIC', 'PRIC', 'GAIC')
	
-- End of Surety ICP fix

			DECLARE @vdt_partition_date DATETIME;
			SELECT  @vdt_partition_date = current_partition_date
			FROM    EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL';
        
			DECLARE @vdtCloseDate DATETIME;
			SELECT top 1 @vdtCloseDate = Closedate+1
			FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
			where CloseDate < @vdt_partition_date
			order by CloseDate desc

			UPDATE RDC
			SET RDC.RPTNG_DT = n_rp.day_code
			FROM EDW_STAGING.dragon.tds_claims RDC
				INNER JOIN EDW_PREPROD.dbo.MAP_TIME TD
					ON TD.day_code = RDC.POSTNG_DT collate database_default
				INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT
					ON MT.day_code = RDC.POSTNG_DT collate database_default
				CROSS APPLY AW_STG..get_transaction_date(MT.K2PERIOD_OF_TIME,
															'2017-01-01'
														) x
				JOIN EDW_PREPROD..accounting_periods ap
					ON x.accounting_period_key = ap.accounting_period_key
				JOIN EDW_PREPROD..MAP_TIME n_rp
					ON ap.accounting_period_date = n_rp.K2PERIOD_OF_TIME
					   AND n_rp.DAY_OF_MONTH != 'Not classified at this level'
				JOIN EDW_PREPROD..MAP_TIME n_mt
					ON x.new_transaction_date = n_mt.K2PERIOD_OF_TIME
					   AND n_mt.DAY_OF_MONTH != 'Not classified at this level'
			WHERE mt.K2PERIOD_OF_TIME >= '2017-04-27'
				  AND RDC.POSTNG_DT != n_mt.DAY_CODE collate database_default 
				  AND RDC.CLM_PMT_AUTH_DATE >= @vdtCloseDate;

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

