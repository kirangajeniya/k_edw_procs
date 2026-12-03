-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Clm_Claims_Trx_Data




CREATE  PROCEDURE [SSIS].[usp_DRW_Clm_Claims_Trx_Data] 
AS 

	/*****************************************************************************

			proc is called by PKG_ETL_ALL_PostLoad, process group #3
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
	**
			* 01/23/12	Vikram Bade			1.00			Initial Script
			* 01/23/12	Vikram Bade			2.00			Added FILTER TO ONLY PICK CEDED DATA "WHERE ACCOUNTINGDATE < '2011-12-01 00:00:00.0000000'"
															This will ONLY load Historical  Data and NEW Data AFTER CUTOFF date is loaded from Procede.
															Delete Statement added in lines 422,544,784
			* 04/12/12	Vikram Bade			1.01			Changed the Cut Off Date to 01-Mar-2012
			* 04/30/12	Vikram Bade			1.01			Changed the Cut Off Date to 01-Apr-2012 while deploying to PROD.
			* 06/05/12	Gray Eastaugh		2.01			Changed the subro/salvage for defense paid 
			* 07/16/12	Gray Eastaugh		2.02			Multi-currency additions for SME project
			* 11/06/12	Gray Eastaugh		2.03			Added the sign flip for MVMT_AMT fields for Subro/Salvage
			* 11/27/12	Tom Pickrell		2.04			Add code for Direct_Master_Policy for transactions in ivos for a policy not setup in dragon yet
			* 01/30/13	Tom Pickrell		3.00			Performance tune
			* 02/13/13	Gray Eastaugh		3.01			Original currency update for reserve offsets from payments
			* 02/13/13	Tom Pickrell		3.02			Remove stat creation as they already exist as TDS_CLAIM_DRW is now truncated
			* 03/01/13	Tom Pickrell		3.03			Adjust code for TRANSACTION_ID for subid as cast(TRX.subid as varchar(10))
			* 03/20/13	Gray Eastaugh		3.04			Adjust original currency reserve offset to ignore recovery amounts on 'fake transactions'
			* 06/18/13	Gray Eastaugh		3.05			Use iVOS exchangerate field instead of hard coded value
			* 06/19/14	Tom Pickrell		3.06			Add PAYMENTDELIVERYTYPE for gross payments from ivos
			* 12/05/14	Tom Pickrell		3.07			Update logic to use accident state from ivos instead of assured state for Casualty Automobile product
			* 02/17/15	Tom Pickrell		3.08			Convert carrier AWSLIC to DSI
			* 07/09/15  Gray Eastaugh		3.09			Add ICP rule for AWAE (SME C7 out of London)
			* 07/17/15	Tom Pickrell		3.10			Convert carrier AWSIC to DNA
			* 07/19/16	Gray Eastaugh						Surety ICP logic     
			* 04/04/17	Tom Pickrell						Add PAYMENT_COMMENT for gross payments from ivos
			* 05/01/17	Tom Pickrell						Update logic to use accident state from ivos instead of assured state for Canadian policies
			* 09Aug2017	Carlos Goncalves					Add 3 new columns for gross payments
			* 03Oct2017	Carlos Goncalves					New Reserve Categories (Medical, Deductible - Medical, Medical Subro/Salvage and Medical Deductible Recovery)
			* 12/13/18	Tom Pickrell						Update to only process transactions >= current partition date
			* 02/20/2019 Sekhar Mandava                     Modifyed the Fake Transaction if rsrv.currency_code  <>  paid currency_code 
			* 3/26/2019	Tom Pickrell						Fix Update to only process transactions >= current partition date to use K2PERIOD_OF_TIME from map_time
			* 2019-04-25 Gray Eastaugh						Split subro/salvage change
			* 2019-11-21 Tom Pickrell						Fix subro/salvage multiply by -1 code and add code for deductible subro/salvage recovery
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
		
			TRUNCATE TABLE edw_staging.dbo.map_drw_cov_occ

			INSERT INTO edw_staging.dbo.map_drw_cov_occ
			select distinct policycode,COV_FLG_1
			from EDW_STAGING.dbo.STG_CBE_Coverage_DRW cov 
			where cov.coveragetype='Occurrence'

			DECLARE @vdt_partition_date DATETIME;
			SELECT  @vdt_partition_date = current_partition_date
			FROM    EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL';
        
			DECLARE @vdtCloseDate DATETIME;
			SELECT top 1 @vdtCloseDate = Closedate+1
			FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
			where CloseDate < @vdt_partition_date
			order by CloseDate desc

			DELETE TDS
			  FROM EDW_Staging.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON tds.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate

			-- CLAIM PAYMENTS

			INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			SELECT 
				  AD_ID                    = cast('6010967' as varchar(10)), 
				  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
				  TRANSACTION_ID           = CAST('CP-' + LEFT(cast(TRX.subid as varchar(10)) + cast(TRX.PAYMENT_ID as varchar(10)),10) as VARCHAR(50)),
				  TRANSACTION_DATE         = cast(TRX.add_date as datetime ),
				  TRANSACTION_REF          = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)) ,
				  TRANSACTION_NOTE         = cast(LTRIM(RTRIM(RESERVECATEGORY)) as varchar(2000)) ,
				  SUB_BATCH_ID             = cast('DR99999' as varchar(10)) ,
				  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
											 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
											 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
				  CLAIM_MVMT_TYPE_2        = cast(TRX.RESERVECATEGORY_EDW as varchar(10)) ,
				  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)) ,
				  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
				  GGN_OUTSTANDING_TYPE     = cast('7203509' as varchar(10)) ,
				  OS_STATUS                = cast('7203529' as varchar(10)) ,
				  OUTSTANDING_PAYMENT      = cast('508678' as varchar(10)) ,
				  ORIG_ORIGINAL_CURRENCY   = cast(ORIG_CURR.BE_ID as varchar(30)) ,
				  PAYEE                    = payee_id_edw,
				  RI_ATTACHMENT_SEQUENCE   = cast('508699' as varchar(10)) ,
				  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
				  CLAIM_USER               = UPPER(ISNULL('DRW_' + RTRIM(LTRIM(DATAENTRYID)),'-9999')), 
				  MVMT_AMT                 = CASE WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN CAST(TRX.ORIGINALCURRENCY as DECIMAL(38,15)) ELSE CAST(0 as DECIMAL(38,15)) END  ,
				  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
				  MVMT_AMT_USD             = CASE WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND  CAST(TRX.AMOUNTPAID as DECIMAL(38,15))<>0 THEN CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) WHEN RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15))=0 THEN CAST(TRX.AMOUNTRECOVERED as DECIMAL(38,15)) ELSE CAST(0 as DECIMAL(38,15)) END ,
				  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT                 = CASE WHEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) <> 0  THEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) ELSE  0 END ,
				  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT_USD             = CASE WHEN cast(TRX.AMOUNTRECOVERED as decimal(38, 15)) <> 0  THEN cast(TRX.AMOUNTRECOVERED as decimal(38, 15)) ELSE  cast(TRX.AMOUNTPAID as decimal(38, 15)) END ,
				  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  CEDED_MASTER_POLICY      = cast('9033237' as varchar(30)) ,
				  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(TRX.CLAIM_ID)) + LTRIM(RTRIM(TRX.CLAIMANT_ID)) as varchar(20)) ,
				  PAYMENT_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_FROM_DAY        = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_TO_DAY          = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  REPORTING_DAY            = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  POSTING_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  TRANSACTION_DATE_DAY     = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  STATSHEADERSEQ           = cast('DRC' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  STATSSECTIONSEQ          = cast('DRC' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  CLM_TXN_HDR              = cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  CLM_TXN_AMT              = cast('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
				  CLAIM_PAYMENT_AUTHORISER = APPROVALID_EDW, --cast((select be_id from EDW_PREPROD.dbo.ATT_AUTH_BY AUTHBY where TRX.APPROVALID_EDW=AUTHBY.AUTHORIZED_BY_CODE collate database_default  AND AUTHBY.END_DATE='12/31/9999') as varchar(10)), --cast(AUTHBY.BE_ID as varchar(10)) ,
				  PAYMENT_AUTH_DATE        = cast(PROCESSED_DATE as datetime) ,
				  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
				  CLM_TXN_ASLOB            = cast(ASLOB as varchar(10)) ,
				  CLAIMTRANSACTIONFXRATE   = cast(EXCHANGERATE as decimal(38, 15)) ,
				  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
				  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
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
			end,
				  TRANSACTIONTYPE               = cast(ISNULL(TRANSACTIONTYPE,'Uncoded') as VARCHAR(100)),
				  PARTICIPANT                   = cast('7061534' as VARCHAR(50)),
				  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
				  EDW_TRAN_CHECK                = cast('' as varchar(10)),
				  REC_PAY_FLAG                  = cast(CASE WHEN CAST(AMOUNTRECOVERED as MONEY)<>0 THEN 'RECOVERED' ELSE 'PAID' END as VARCHAR(10)),
				  FINPRODGRP                    = CAST(TRX.FINPRODGRP as VARCHAR(25)),
				  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
				  COVERAGE                      = CAST(TRX.COVERAGE as VARCHAR(50)),
				  -- tq 7th may 2010
				  INVOICE_NUMBER                = cast(INVOICE_NUMBER as VARCHAR(35)) ,
				  MEDICAL_1099                  = cast(MEDICAL_1099 as VARCHAR(2))  ,
				  ATTORNEY_1099                 = cast(ATTORNEY_1099 as VARCHAR(2)) ,
				  CLAIMANT_OTHER_INCOME_1099    = cast(CLAIMANT_OTHER_INCOME_1099 as VARCHAR(2)),
				  PAYMENTMETHOD                 = cast(PAYMENTMETHOD as VARCHAR(25)),
				  PAYMENTDELIVERYTYPE           = isnull(PAYMENTDELIVERYTYPE,'Uncoded'),
				  PAYMENT_COMMENT,
				  TRX.ROUTING_NUMBER,
				  TRX.ACCOUNT_NUMBER, 
				  TRX.STANDARD_ENTRY_CLASS_CODE
			FROM
				  src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS TRX INNER JOIN
				  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ADD_DATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON TRX.PROCESSED_DATE_EDW=PROCESS_DATE.DAY_CODE collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CURR ON TRX.CURRENCY_CODE=ORIG_CURR.OLD_ORIG_CURR_CD collate database_default AND ORIG_CURR.END_DATE='12/31/9999'	
			where TRX.PROCESSED_DATE >= @vdtCloseDate

			-- CLAIM RESERVES
			INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			SELECT 
				  AD_ID                    = cast( '6010967' as varchar(10)), 
				  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
				  TRANSACTION_ID           = 'CR-' + LEFT(cast(trx.subid as varchar(10)) + cast(trx.RESERVE_ID as varchar(10)),10),
				  TRANSACTION_DATE         = cast( trx.add_date as datetime ),
				  TRANSACTION_REF          = cast( trx.policy_number + '/' + trx.subid as varchar(255)) ,
				  TRANSACTION_NOTE         = cast( LTRIM(RTRIM(RESERVECATEGORY))  as varchar(2000)) ,
				  SUB_BATCH_ID             = cast(  'DR99999' as varchar(10)) ,
				  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
											 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
											 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
				  CLAIM_MVMT_TYPE_2        = cast(RESERVECATEGORY_EDW as varchar(10)) ,
				  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)) ,
				  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
				  GGN_OUTSTANDING_TYPE     = cast('508685' as varchar(10)) ,
				  OS_STATUS                = cast('7203533' as varchar(10)) ,
				  OUTSTANDING_PAYMENT      = cast('508671' as varchar(10)) ,
				  ORIG_ORIGINAL_CURRENCY   = cast(ORIG_CURR.BE_ID as varchar(30)) ,
				  PAYEE                    = cast('7065194' as varchar(10)) ,
				  RI_ATTACHMENT_SEQUENCE   = cast('508699' as varchar(10)) ,
				  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
				  CLAIM_USER               = UPPER(ISNULL('DRW_' + RTRIM(LTRIM(DATAENTRYID)),'-9999')), -- cast(CLMUSR.BE_ID as varchar(10)) ,
				  MVMT_AMT                 = cast(ORIGINALCURRENCY as decimal(38, 15)) ,
				  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
				  MVMT_AMT_USD             = cast(AMOUNT as decimal(38, 15)) ,
				  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT                 = cast(ORIGINALCURRENCY as decimal(38, 15)) ,
				  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT_USD             = cast(AMOUNT as decimal(38, 15)) ,
				  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  CEDED_MASTER_POLICY      = cast('9033237' as varchar(10)) ,
				  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(trx.CLAIM_ID)) + LTRIM(RTRIM(trx.CLAIMANT_ID)) as varchar(20)) ,
				  PAYMENT_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_FROM_DAY        = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_TO_DAY          = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  REPORTING_DAY            = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  POSTING_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  TRANSACTION_DATE_DAY     = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  STATSHEADERSEQ           = cast(null as varchar(255)) ,
				  STATSSECTIONSEQ          = cast(null as varchar(255)) ,
				  CLM_TXN_HDR              =  cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(255)) ,
				  CLM_TXN_AMT              =  cast('DCR' + CAST(RESERVE_ID AS VARCHAR(25)) as varchar(255)) ,
				  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
				  CLAIM_PAYMENT_AUTHORISER = APPROVALID_EDW, -- cast(AUTHBY.BE_ID as varchar(10)) ,
				  PAYMENT_AUTH_DATE        = cast(PROCESSED_DATE as datetime) ,
				  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
				  CLM_TXN_ASLOB            = cast(ASLOB as varchar(10)) ,
				  CLAIMTRANSACTIONFXRATE   = cast(EXCHANGERATE as decimal(38, 15)) ,
				  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
				  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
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
			end,
				  TRANSACTIONTYPE               = 'Darwin reserve transaction',
				  PARTICIPANT                   = cast('7061534' as VARCHAR(100)),
				  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
				  EDW_TRAN_CHECK                = cast('' as varchar(10)),
				  REC_PAY_FLAG                  = '',
				  FINPRODGRP                    = CAST(TRX.FINPRODGRP as VARCHAR(25)),
				  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
				  COVERAGE                      = CAST(TRX.COVERAGE as VARCHAR(50)),
				  -- tq 7th may 2010
				  INVOICE_NUMBER                = '',
				  MEDICAL_1099                  = '',
				  ATTORNEY_1099                 = '',
				  CLAIMANT_OTHER_INCOME_1099    = '',
				  PAYMENTMETHOD                 = '',
				  PAYMENTDELIVERYTYPE           = '',
				  PAYMENT_COMMENT               = '',
				  ROUTING_NUMBER				= '',
				  ACCOUNT_NUMBER				= '',
				  STANDARD_ENTRY_CLASS_CODE		= ''

			FROM
				  src_drw_db.dbo.V_EDW_CLAIM_GROSS_RESERVES TRX INNER JOIN
				  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ADD_DATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_TIME PROCESS_DATE ON TRX.PROCESSED_DATE_EDW=PROCESS_DATE.DAY_CODE collate database_default  AND PROCESS_DATE.END_DATE='12/31/9999' INNER JOIN
				  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CURR ON TRX.CURRENCY_CODE=ORIG_CURR.OLD_ORIG_CURR_CD collate database_default AND ORIG_CURR.END_DATE='12/31/9999'	
			where TRX.PROCESSED_DATE >= @vdtCloseDate


			-- CLAIM CEDED PAYMENTS
			--INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			--SELECT 
			--	  AD_ID                    = cast('6010967' as varchar(10)), 
			--	  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
			--	  TRANSACTION_ID           = 'RP-' + LEFT(cast(TRX.subid as varchar(10)) + cast(TRX.TRANSACTION_ID_EDW as varchar(10)),10),
			--	  TRANSACTION_DATE         = cast(TRX.ACCOUNTINGDATE as datetime ),
			--	  TRANSACTION_REF          = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)) ,
			--	  TRANSACTION_NOTE         = cast(LTRIM(RTRIM(TREATYNAME)) + ' - ' + TREATYLAYERDESC as varchar(2000)) ,
			--	  SUB_BATCH_ID             = cast('DR99999' as varchar(10)) ,
			--	  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
			--								 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
			--								 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
			--	  CLAIM_MVMT_TYPE_2        = cast(MVMT_TYPE2_CD as varchar(10)) ,
			--	  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)),
			--	  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
			--	  GGN_OUTSTANDING_TYPE     = cast('7203509' as varchar(10)),
			--	  OS_STATUS                = cast('7203529' as varchar(10)),
			--	  OUTSTANDING_PAYMENT      = cast('508678' as varchar(10)),
			--	  ORIG_ORIGINAL_CURRENCY   = cast('7065046' as varchar(10)),
			--	  PAYEE                    = cast('7065194' as varchar(10)),
			--	  RI_ATTACHMENT_SEQUENCE   = cast('508692' as varchar(10)),
			--	  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLAIM_USER               = cast('7203604' as varchar(10)) ,
			--	  MVMT_AMT                 = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END ,
			--	  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  MVMT_AMT_USD             = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END ,
			--	  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT                 = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END ,
			--	  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT_USD             = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END ,
			--	  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  CEDED_MASTER_POLICY      = cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) as varchar(30)) ,
			--	  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(TRX.CLAIM_ID)) + LTRIM(RTRIM(TRX.CLAIMANT_ID)) as varchar(20)) ,
			--	  PAYMENT_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_FROM_DAY        = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_TO_DAY          = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  REPORTING_DAY            = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  POSTING_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  TRANSACTION_DATE_DAY     = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  STATSHEADERSEQ           = cast('DRCRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  STATSSECTIONSEQ          = cast('DRCRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  CLM_TXN_HDR              = cast('DCPRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  CLM_TXN_AMT              = cast('DCPRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
			--	  CLAIM_PAYMENT_AUTHORISER = cast('-9999' as varchar(10)) ,  -- Uncoded
			--	  PAYMENT_AUTH_DATE        = cast(ACCOUNTINGDATE as datetime) ,
			--	  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
			--	  CLM_TXN_ASLOB            = cast(ASLOB as varchar(10)) ,
			--	  CLAIMTRANSACTIONFXRATE   = cast(1.0000000000 as decimal(38, 15)) ,
			--	  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			--	  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
			--	case 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWNAC' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWRE' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWAE' THEN '0.85'
			--else '0'
			--end,
			--	  TRANSACTIONTYPE               = cast('Uncoded' as VARCHAR(100)),
			--	  PARTICIPANT                   = cast(PART.BE_ID as VARCHAR(100)),
			--	  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
			--	  EDW_TRAN_CHECK                = cast('' as varchar(10)),
			--	  REC_PAY_FLAG                  = '',
			--	  FINPRODGRP                    = CAST(TRX.FINPRODUCTGROUP as VARCHAR(25)),
			--	  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
			--	  COVERAGE                      = CAST(NULL as VARCHAR(50)),
			--	  -- tq 7th may 2010
			--	  INVOICE_NUMBER                = '',
			--	  MEDICAL_1099                  = '',
			--	  ATTORNEY_1099                 = '',
			--	  CLAIMANT_OTHER_INCOME_1099    = '',
			--	  PAYMENTMETHOD                 = '',
			--	  PAYMENTDELIVERYTYPE           = '',
			--	  PAYMENT_COMMENT               = '',
			--	  ROUTING_NUMBER				= '',
			--	  ACCOUNT_NUMBER				= '',
			--	  STANDARD_ENTRY_CLASS_CODE		= ''
			
			--FROM
			--	  src_drw_db.dbo.V_EDW_CLAIM_CEDED_PAYMENTS TRX INNER JOIN
			--	  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ACCOUNTINGDATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_PARTICIPANT PART ON TRX.REINSURERID_EDW=PART.PART_CD collate database_default AND PART.END_DATE='12/31/9999'




			-- CLAIM CEDED RESERVES
			--INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			--SELECT 
			--	  AD_ID                    = cast('6010967' as varchar(10)), 
			--	  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
			--	  TRANSACTION_ID           = 'RR-' + LEFT(cast(TRX.subid as varchar(10)) + cast(TRX.TRANSACTION_ID_EDW as varchar(10)),10),
			--	  TRANSACTION_DATE         = cast(TRX.ACCOUNTINGDATE as datetime ),
			--	  TRANSACTION_REF          = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)) ,
			--	  TRANSACTION_NOTE         = cast(LTRIM(RTRIM(TREATYNAME)) + ' - ' + TREATYLAYERDESC as varchar(2000)) ,
			--	  SUB_BATCH_ID             = cast('DR99999' as varchar(10)) ,
			--	  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
			--								 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
			--								 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
			--	  CLAIM_MVMT_TYPE_2        = cast(MVMT_TYPE2_CD as varchar(10)) ,
			--	  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)) ,
			--	  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
			--	  GGN_OUTSTANDING_TYPE     = cast('508685' as varchar(10)) ,
			--	  OS_STATUS                = cast('7203533' as varchar(10)) ,
			--	  OUTSTANDING_PAYMENT      = cast('508671' as varchar(10)) ,
			--	  ORIG_ORIGINAL_CURRENCY   = cast('7065046' as varchar(10)) ,
			--	  PAYEE                    = cast('7065194' as varchar(10)) ,
			--	  RI_ATTACHMENT_SEQUENCE   = cast('508692' as varchar(10)) ,
			--	  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLAIM_USER               = cast('7203604' as varchar(10)) ,
			--	  MVMT_AMT                 = CASE WHEN CAST(INCRDCEDEDLOSS AS MONEY) <> 0 THEN CAST(INCRDCEDEDLOSS AS MONEY) ELSE  cast(INCRDCEDEDALAE as MONEY) END ,
			--	  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  MVMT_AMT_USD             = CASE WHEN CAST(INCRDCEDEDLOSS AS MONEY) <> 0 THEN CAST(INCRDCEDEDLOSS AS MONEY) ELSE  cast(INCRDCEDEDALAE as MONEY) END ,
			--	  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT                 = CASE WHEN CAST(INCRDCEDEDLOSS AS MONEY) <> 0 THEN CAST(INCRDCEDEDLOSS AS MONEY) ELSE  cast(INCRDCEDEDALAE as MONEY) END ,
			--	  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT_USD             = CASE WHEN CAST(INCRDCEDEDLOSS AS MONEY) <> 0 THEN CAST(INCRDCEDEDLOSS AS MONEY) ELSE  cast(INCRDCEDEDALAE as MONEY) END ,
			--	  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  CEDED_MASTER_POLICY      = cast(('DRI_'  + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+ TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM)) + TRX.LAYER_NUM) as varchar(30)) ,
			--	  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(TRX.CLAIM_ID)) + LTRIM(RTRIM(TRX.CLAIMANT_ID)) as varchar(20)) ,
			--	  PAYMENT_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_FROM_DAY        = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_TO_DAY          = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  REPORTING_DAY            = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  POSTING_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  TRANSACTION_DATE_DAY     = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  STATSHEADERSEQ           = cast(null as varchar(255)) ,
			--	  STATSSECTIONSEQ          = cast(null as varchar(255)),
			--	  CLM_TXN_HDR              = cast('DCRRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  CLM_TXN_AMT              = cast('DCRRI' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
			--	  CLAIM_PAYMENT_AUTHORISER = cast('-9999' as varchar(10)) ,  -- Uncoded
			--	  PAYMENT_AUTH_DATE        = cast(ACCOUNTINGDATE as datetime) ,
			--	  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
			--	  CLM_TXN_ASLOB            = cast(ASLOB as varchar(10)) ,
			--	  CLAIMTRANSACTIONFXRATE   = cast(1.0000000000 as decimal(38, 15)) ,
			--	  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			--	  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
			--	case 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWNAC' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWRE' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWAE' THEN '0.85'
			--else '0'
			--end,
			--	  TRANSACTIONTYPE               = cast('Uncoded' as VARCHAR(100)),
			--	  PARTICIPANT                   = cast(PART.BE_ID as VARCHAR(100)),
			--	  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
			--	  EDW_TRAN_CHECK                = cast('' as varchar(10)),
			--	  REC_PAY_FLAG                  = '',
			--	  FINPRODGRP                    = CAST(TRX.FINPRODUCTGROUP as VARCHAR(25)),
			--	  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
			--	  COVERAGE                      = CAST(NULL as VARCHAR(50)),
			--	  -- tq 7th may 2010
			--	  INVOICE_NUMBER                = '',
			--	  MEDICAL_1099                  = '',
			--	  ATTORNEY_1099                 = '',
			--	  CLAIMANT_OTHER_INCOME_1099    = '',
			--	  PAYMENTMETHOD                 = '',
			--	  PAYMENTDELIVERYTYPE           = '',
			--	  PAYMENT_COMMENT               = '',
			--	  ROUTING_NUMBER				= '',
			--	  ACCOUNT_NUMBER				= '',
			--	  STANDARD_ENTRY_CLASS_CODE		= ''

			--FROM
			--	  src_drw_db.dbo.V_EDW_CLAIM_CEDED_RESERVES TRX INNER JOIN
			--	  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ACCOUNTINGDATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_PARTICIPANT PART ON TRX.REINSURERID_EDW=PART.PART_CD collate database_default AND PART.END_DATE='12/31/9999'


			-- FAKE TRANSACTIONS TO EMULATE GENIUS RESERVE ACTIVITY WITH iVOS PAYMENTS  
				-- SM 20190220
				--orig_original_currency column   will be populated from rsrv.currency_code
				----  if rsrv.currency_code  <>  paid currency_code 
				----    mvmt_amt_usd  applying current logic and  amount will  trx orginal  * usd rate  select 1.31160000 * 1.31160000 * 100  -- gbp usd  
				----   tran_amt_usd   amount will  trx orginal  * usd rate 
				-----tran_amt  applying current logic and --select 1.31160000     * (1/1.14800000) * 100   -- gbp to eur  (gbp to usd rate  * ( 1/eur to usd rate) * trx orginal amount 
				------    mvmt_amt  applying current logic and --select 1.31160000     * (1/1.14800000) * 100   -- gbp to eur  (gbp to usd rate  * ( 1/eur to usd rate) * trx orginal amount 
				----- claimtransactionfxrate  will be use fx rate for  using trx processed_date

			INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			SELECT  
				  AD_ID                    = cast( '6010967' as varchar(10)), 
				  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
				  TRANSACTION_ID           = 'CRA-' + LEFT(cast(trx.subid as varchar(10)) + cast(trx.PAYMENT_ID as varchar(10)),10),
				  TRANSACTION_DATE         = cast( trx.add_date as datetime ),
				  TRANSACTION_REF          = cast( trx.policy_number + '/' + trx.subid as varchar(255)) ,
				  TRANSACTION_NOTE         = CASE WHEN trx.RESERVECATEGORY IN ('Deductible - Defense','Deductible - Indemnity', 'Deductible - Medical') THEN trx.RESERVECATEGORY ELSE 'Reserve adjustment transaction' END ,
				  SUB_BATCH_ID             = cast(  'DR99999' as varchar(10)) ,
				  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
											 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
											 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
				  CLAIM_MVMT_TYPE_2        = cast(trx.RESERVECATEGORY_EDW as varchar(10)) ,
				  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)) ,
				  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
				  GGN_OUTSTANDING_TYPE     = cast('508685' as varchar(10)) ,
				  OS_STATUS                = cast('7203533' as varchar(10)) ,
				  OUTSTANDING_PAYMENT      = cast('508671' as varchar(10)) ,
				  ORIG_ORIGINAL_CURRENCY   = cast(ORIG_CURR.BE_ID as varchar(30)) ,
				  PAYEE                    = cast('7065194' as varchar(10)) ,
				  RI_ATTACHMENT_SEQUENCE   = cast('508699' as varchar(10)) ,
				  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
				  CLAIM_USER               = trx.APPROVALID_EDW, --cast(CLMUSR.BE_ID as varchar(10)) ,
				  MVMT_AMT                 = 
				    CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				     CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) <>0 THEN CAST(TRX.ORIGINALCURRENCY as DECIMAL(38,15))  ELSE CAST(0 as DECIMAL(38,15)) END
				  ELSE 
				  CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') AND CAST(TRX.AMOUNTPAID as DECIMAL(38,15)) <>0 THEN
				  
				   round(CAST((CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
				     ELSE CAST(0 as DECIMAL(38,15))  END 
				  END  * -1 ,
				  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)),
				  MVMT_AMT_USD             = 
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				       CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN CAST(TRX.AMOUNTPAID as DECIMAL(38,15))  ELSE CAST(0 as DECIMAL(38,15)) END 
					   ELSE 
					    CASE WHEN trx.RESERVECATEGORY IN ('Indemnity','LAE','Defense','Medical') THEN 
						  
				        round(CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate)   *  cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
						  ELSE CAST(0 as DECIMAL(38,15)) END  
						  END
					    * -1,
				  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT                 = 
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN 
				     CASE WHEN  cast(TRX.AMOUNTPAID as decimal(38, 15)) <>0 THEN cast(TRX.ORIGINALCURRENCY as decimal(38, 15)) * -1 ELSE 0 END
				  ELSE --- IF RSRV.CURRENCY_CODE  <>  paid CURRENCY_CODE  need to covert the original currency fields  --SM 20190220
				     CASE WHEN  cast(TRX.AMOUNTPAID as decimal(38, 15)) <>0 THEN
				   round(CAST((CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT))* cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)  * -1
				   ELSE 0 END

				  END,


				  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
				  TRAN_AMT_USD             = 
				  CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN  
				  CAST(TRX.AMOUNTPAID as decimal(38, 15)) 
				    ELSE 
				  
				        round(CAST(IIF(trx.CURRENCY_CODE= 'USD', 1, RTOCUSD.ExchangeRate)   *  cast( TRX.ORIGINALCURRENCY as decimal(38, 15))  AS DECIMAL(38, 15)),2)
						END 
				  * -1,
				  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
				  CEDED_MASTER_POLICY      = cast('9033237' as varchar(10)) ,
				  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(trx.CLAIM_ID)) + LTRIM(RTRIM(trx.CLAIMANT_ID)) as varchar(20)) ,
				  PAYMENT_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_FROM_DAY        = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  CLM_PAID_TO_DAY          = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  REPORTING_DAY            = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  POSTING_DAY              = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  TRANSACTION_DATE_DAY     = cast(PROCESS_DATE.BE_ID as varchar(10)) ,
				  STATSHEADERSEQ           = cast(null as varchar(255)) ,
				  STATSSECTIONSEQ          = cast(null as varchar(255)) ,
				  CLM_TXN_HDR              =  cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  CLM_TXN_AMT              =  cast('DCRA' + CAST(PAYMENT_ID AS VARCHAR(25)) as varchar(255)) ,
				  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
				  CLAIM_PAYMENT_AUTHORISER = trx.APPROVALID_EDW, -- cast(AUTHBY.BE_ID as varchar(10)) ,
				  PAYMENT_AUTH_DATE        = cast(trx.PROCESSED_DATE as datetime) ,
				  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
				  CLM_TXN_ASLOB            = cast(trx.ASLOB as varchar(10)) ,
				  CLAIMTRANSACTIONFXRATE   = 	 
				              CASE WHEN ISNULL(RSRV.CURRENCY_CODE,TRX.CURRENCY_CODE) = TRX.CURRENCY_CODE THEN   
				                 CAST(trx.EXCHANGERATE as decimal(38, 15)) 
								ELSE 
								  CAST(RT1.ExchangeRate as decimal(38, 15)) END 
								 ,
				  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
				  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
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
			end,
				  TRANSACTIONTYPE               = 'Darwin reserve transaction',
				  PARTICIPANT                   = cast('7061534' as VARCHAR(100)),
				  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
				  EDW_TRAN_CHECK                = cast('' as varchar(10)),
				  REC_PAY_FLAG                  = '',
				  FINPRODGRP                    = CAST(TRX.FINPRODGRP as VARCHAR(25)),
				  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
				  COVERAGE                      = CAST(TRX.COVERAGE as VARCHAR(50)),
				  -- tq 7th may 2010
				  INVOICE_NUMBER                = '',
				  MEDICAL_1099                  = '',
				  ATTORNEY_1099                 = '',
				  CLAIMANT_OTHER_INCOME_1099    = '',
				  PAYMENTMETHOD                 = '',
				  PAYMENTDELIVERYTYPE           = '',
				  PAYMENT_COMMENT               = '',
				  ROUTING_NUMBER				= '',
				  ACCOUNT_NUMBER				= '',
				  STANDARD_ENTRY_CLASS_CODE		= ''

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
	   
				  
			where TRX.PROCESSED_DATE >= @vdtCloseDate

			-- CLAIM CEDED PAYMENTS
			--INSERT INTO EDW_STAGING.dbo.TDS_CLAIM_DRW
			--SELECT 
			--	  AD_ID                    = cast('6010967' as varchar(10)), 
			--	  BATCH_ID                 = 'DR' + convert(varchar,getdate()-1,112) ,
			--	  TRANSACTION_ID           = 'CRR-' + LEFT(cast(TRX.subid as varchar(10)) + cast(TRX.TRANSACTION_ID_EDW as varchar(10)),10),
			--	  TRANSACTION_DATE         = cast(TRX.ACCOUNTINGDATE as datetime ),
			--	  TRANSACTION_REF          = cast(TRX.policy_number + '/' + cast(TRX.subid as varchar(10)) as varchar(255)) ,
			--	  TRANSACTION_NOTE         = cast(LTRIM(RTRIM(TREATYNAME)) + ' - ' + TREATYLAYERDESC as varchar(2000)) ,
			--	  SUB_BATCH_ID             = cast('DR99999' as varchar(10)) ,
			--	  Direct_Master_Policy     = case when CLM.SUBID_EDW like 'DCLM-%' then cast('DC'+ substring(CLM.SUBID_EDW,2,17) + '2' as varchar(20)) else 
			--								 case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + clm.ACCIDENT_STATE + '2' as varchar(20)) ELSE 
			--								 cast('DC'+ cast(CLM.subid_EDW as varchar(10)) + INSURED_STATE + '2' as varchar(20)) end end, 
			--	  CLAIM_MVMT_TYPE_2        = cast(MVMT_TYPE2_CD as varchar(10)) ,
			--	  AUTHORISATION_STATUS     = cast('7203567' as varchar(10)),
			--	  FGU_AMOUNT               = cast('508664' as varchar(10)) ,
			--	  GGN_OUTSTANDING_TYPE     = cast('508685' as varchar(10)),
			--	  OS_STATUS                = cast('7203533' as varchar(10)),
			--	  OUTSTANDING_PAYMENT      = cast('508671' as varchar(10)),
			--	  ORIG_ORIGINAL_CURRENCY   = cast('7065046' as varchar(10)),
			--	  PAYEE                    = cast('7065194' as varchar(10)),
			--	  RI_ATTACHMENT_SEQUENCE   = cast('508692' as varchar(10)),
			--	  ENTRY_DATE_DAY           = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLAIM_USER               = cast('7203604' as varchar(10)) ,
			--	  MVMT_AMT                 = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END *-1 ,
			--	  MVMT_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  MVMT_AMT_USD             = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END *-1,
			--	  MVMT_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT                 = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END *-1,
			--	  TRAN_AMT_UOM             = cast('$M_100903' as varchar(10)) ,
			--	  TRAN_AMT_USD             = CASE WHEN CAST(PAIDCEDEDLOSS AS MONEY) <> 0 THEN CAST(PAIDCEDEDLOSS AS MONEY) ELSE  cast(PAIDCEDEDALAE as MONEY) END *-1,
			--	  TRAN_AMT_USD_UOM         = cast('$M_100903' as varchar(10)) ,
			--	  CEDED_MASTER_POLICY      = cast(('DRI_'  + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) as varchar(30)) ,
			--	  CLAIM_SECTION            = cast('D' + LTRIM(RTRIM(TRX.CLAIM_ID)) + LTRIM(RTRIM(TRX.CLAIMANT_ID)) as varchar(20)) ,
			--	  PAYMENT_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_FROM_DAY        = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  CLM_PAID_TO_DAY          = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  REPORTING_DAY            = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  POSTING_DAY              = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  TRANSACTION_DATE_DAY     = cast(TRX_DATE.BE_ID as varchar(10)) ,
			--	  STATSHEADERSEQ           = cast('DRCRR' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  STATSSECTIONSEQ          = cast('DRCRR' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  CLM_TXN_HDR              = cast('DCPRR' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  CLM_TXN_AMT              = cast('DCPRR' + CAST(TRANSACTION_ID_EDW AS VARCHAR(25)) as varchar(255)) ,
			--	  AMOUNT_RETAINED_FLAG     = cast('28598837' as varchar(10)) ,
			--	  CLAIM_PAYMENT_AUTHORISER = cast('-9999' as varchar(10)) ,  -- Uncoded
			--	  PAYMENT_AUTH_DATE        = cast(ACCOUNTINGDATE as datetime) ,
			--	  PAYMENT_AUTH_TIME        = cast('00:00:00' as varchar(255)) ,
			--	  CLM_TXN_ASLOB            = cast(ASLOB as varchar(10)) ,
			--	  CLAIMTRANSACTIONFXRATE   = cast(1.0000000000 as decimal(38, 15)) ,
			--	  TRANSACTIONICPFLAG       = case when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			--	  TRANSACTIONICP           = case when CARRIER_ABBREV = 'AWAU' then
			--	case 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007' then  '0.7' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWNAC' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWRE' then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV in ( 'DSI','AWSLIC' ) then
			--	case
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and  CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2010' then  '0.63' 
			--		when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '01/01/2010' then  '0.70' 
			--		else '0'
			--	end
			--when CARRIER_ABBREV = 'AWAE' THEN '0.85'
			--else '0'
			--end,
			--	  TRANSACTIONTYPE               = cast('Darwin Ceded Reserve Transaction' as VARCHAR(100)),
			--	  PARTICIPANT                   = cast(PART.BE_ID as VARCHAR(100)),
			--	  TRANSACTION_INS_CD            = cast(TRX.CARRIER AS VARCHAR(50)),
			--	  EDW_TRAN_CHECK                = cast('' as varchar(10)),
			--	  REC_PAY_FLAG                  = '',
			--	  FINPRODGRP                    = CAST(TRX.FINPRODUCTGROUP as VARCHAR(25)),
			--	  RESERVEGROUP                  = CAST(TRX.RESERVEGROUP as VARCHAR(50)),
			--	  COVERAGE                      = CAST(NULL as VARCHAR(50)),
			--	  -- tq 7th may 2010
			--	  INVOICE_NUMBER                = '',
			--	  MEDICAL_1099                  = '',
			--	  ATTORNEY_1099                 = '',
			--	  CLAIMANT_OTHER_INCOME_1099    = '',
			--	  PAYMENTMETHOD                 = '',
			--	  PAYMENTDELIVERYTYPE           = '',
			--	  PAYMENT_COMMENT               = '',
			--	  ROUTING_NUMBER				= '',
			--	  ACCOUNT_NUMBER				= '',
			--	  STANDARD_ENTRY_CLASS_CODE		= ''

			--FROM
			--	  src_drw_db.dbo.V_EDW_CLAIM_CEDED_PAYMENTS TRX INNER JOIN
			--	  src_drw_db.dbo.V_EDW_CLAIM_MASTER CLM ON CLM.CLAIM_ID=TRX.CLAIM_ID AND CLM.CLAIMANT_ID=TRX.CLAIMANT_ID INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_TIME TRX_DATE ON TRX.ACCOUNTINGDATE_EDW=TRX_DATE.DAY_CODE collate database_default AND TRX_DATE.END_DATE='12/31/9999' INNER JOIN
			--	  EDW_PREPROD.dbo.MAP_PARTICIPANT PART ON TRX.REINSURERID_EDW=PART.PART_CD collate database_default AND PART.END_DATE='12/31/9999'

			-- Fix for claim '2016025498 - 1' transactions prior to 5/1/2017 loss state was origianlly Ontario, add transactions to move to Saskatchewan in 2017/05 accounting period

			--update EDW_Staging.dbo.TDS_CLAIM_DRW
			--set Direct_Master_Policy = 'DC1795753ON2'
			--where claim_section = 'D161985178007'
			--and TRANSACTION_DATE < '5/1/2017'

			INSERT INTO EDW_Staging.dbo.TDS_CLAIM_DRW
					   (AD_ID
					   ,BATCH_ID
					   ,TRANSACTION_ID
					   ,TRANSACTION_DATE
					   ,TRANSACTION_REF
					   ,TRANSACTION_NOTE
					   ,SUB_BATCH_ID
					   ,Direct_Master_Policy
					   ,CLAIM_MVMT_TYPE_2
					   ,AUTHORISATION_STATUS
					   ,FGU_AMOUNT
					   ,GGN_OUTSTANDING_TYPE
					   ,OS_STATUS
					   ,OUTSTANDING_PAYMENT
					   ,ORIG_ORIGINAL_CURRENCY
					   ,PAYEE
					   ,RI_ATTACHMENT_SEQUENCE
					   ,ENTRY_DATE_DAY
					   ,CLAIM_USER
					   ,MVMT_AMT
					   ,MVMT_AMT_UOM
					   ,MVMT_AMT_USD
					   ,MVMT_AMT_USD_UOM
					   ,TRAN_AMT
					   ,TRAN_AMT_UOM
					   ,TRAN_AMT_USD
					   ,TRAN_AMT_USD_UOM
					   ,CEDED_MASTER_POLICY
					   ,CLAIM_SECTION
					   ,PAYMENT_DAY
					   ,CLM_PAID_FROM_DAY
					   ,CLM_PAID_TO_DAY
					   ,REPORTING_DAY
					   ,POSTING_DAY
					   ,TRANSACTION_DATE_DAY
					   ,STATSHEADERSEQ
					   ,STATSSECTIONSEQ
					   ,CLM_TXN_HDR
					   ,CLM_TXN_AMT
					   ,AMOUNT_RETAINED_FLAG
					   ,CLAIM_PAYMENT_AUTHORISER
					   ,PAYMENT_AUTH_DATE
					   ,PAYMENT_AUTH_TIME
					   ,CLM_TXN_ASLOB
					   ,CLAIMTRANSACTIONFXRATE
					   ,TRANSACTIONICPFLAG
					   ,TRANSACTIONICP
					   ,TRANSACTIONTYPE
					   ,PARTICIPANT
					   ,TRANSACTION_INS_CD
					   ,EDW_TRAN_CHECK
					   ,REC_PAY_FLAG
					   ,FINPRODGRP
					   ,RESERVEGROUP
					   ,COVERAGE
					   ,INVOICE_NUMBER
					   ,MEDICAL_1099
					   ,ATTORNEY_1099
					   ,CLAIMANT_OTHER_INCOME_1099
					   ,PAYMENTMETHOD
					   ,PAYMENTDELIVERYTYPE
					   ,PAYMENT_COMMENT
					   ,ROUTING_NUMBER
					   ,ACCOUNT_NUMBER
				       ,STANDARD_ENTRY_CLASS_CODE
)
			SELECT tds_adj.AD_ID
				  ,'DR' + convert(varchar,getdate()-1,112)
				  ,tds_adj.TRANSACTION_ID
				  ,tds_adj.TRANSACTION_DATE
				  ,tds_adj.TRANSACTION_REF
				  ,tds_adj.TRANSACTION_NOTE
				  ,tds_adj.SUB_BATCH_ID
				  ,tds_adj.Direct_Master_Policy
				  ,tds_adj.CLAIM_MVMT_TYPE_2
				  ,tds_adj.AUTHORISATION_STATUS
				  ,tds_adj.FGU_AMOUNT
				  ,tds_adj.GGN_OUTSTANDING_TYPE
				  ,tds_adj.OS_STATUS
				  ,tds_adj.OUTSTANDING_PAYMENT
				  ,tds_adj.ORIG_ORIGINAL_CURRENCY
				  ,tds_adj.PAYEE
				  ,tds_adj.RI_ATTACHMENT_SEQUENCE
				  ,tds_adj.ENTRY_DATE_DAY
				  ,tds_adj.CLAIM_USER
				  ,tds_adj.MVMT_AMT
				  ,tds_adj.MVMT_AMT_UOM
				  ,tds_adj.MVMT_AMT_USD
				  ,tds_adj.MVMT_AMT_USD_UOM
				  ,tds_adj.TRAN_AMT
				  ,tds_adj.TRAN_AMT_UOM
				  ,tds_adj.TRAN_AMT_USD
				  ,tds_adj.TRAN_AMT_USD_UOM
				  ,tds_adj.CEDED_MASTER_POLICY
				  ,tds_adj.CLAIM_SECTION
				  ,tds_adj.PAYMENT_DAY
				  ,tds_adj.CLM_PAID_FROM_DAY
				  ,tds_adj.CLM_PAID_TO_DAY
				  ,tds_adj.REPORTING_DAY
				  ,tds_adj.POSTING_DAY
				  ,tds_adj.TRANSACTION_DATE_DAY
				  ,tds_adj.STATSHEADERSEQ
				  ,tds_adj.STATSSECTIONSEQ
				  ,tds_adj.CLM_TXN_HDR
				  ,tds_adj.CLM_TXN_AMT
				  ,tds_adj.AMOUNT_RETAINED_FLAG
				  ,tds_adj.CLAIM_PAYMENT_AUTHORISER
				  ,tds_adj.PAYMENT_AUTH_DATE
				  ,tds_adj.PAYMENT_AUTH_TIME
				  ,tds_adj.CLM_TXN_ASLOB
				  ,tds_adj.CLAIMTRANSACTIONFXRATE
				  ,tds_adj.TRANSACTIONICPFLAG
				  ,tds_adj.TRANSACTIONICP
				  ,tds_adj.TRANSACTIONTYPE
				  ,tds_adj.PARTICIPANT
				  ,tds_adj.TRANSACTION_INS_CD
				  ,tds_adj.EDW_TRAN_CHECK
				  ,tds_adj.REC_PAY_FLAG
				  ,tds_adj.FINPRODGRP
				  ,tds_adj.RESERVEGROUP
				  ,tds_adj.COVERAGE
				  ,tds_adj.INVOICE_NUMBER
				  ,tds_adj.MEDICAL_1099
				  ,tds_adj.ATTORNEY_1099
				  ,tds_adj.CLAIMANT_OTHER_INCOME_1099
				  ,tds_adj.PAYMENTMETHOD
				  ,tds_adj.PAYMENTDELIVERYTYPE
				  ,tds_adj.PAYMENT_COMMENT
				  ,tds_adj.ROUTING_NUMBER
				  ,tds_adj.ACCOUNT_NUMBER
				  ,tds_adj.STANDARD_ENTRY_CLASS_CODE

			  FROM EDW_Staging.dbo.TDS_CLAIM_DRW_ADJUSTMENTS tds_adj
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON tds_adj.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate

			--- Set this flag below to mark transactions that are either deductible/recovery so they can be easily excluded from
			-- measures during the resultset build process

			UPDATE TDS
			SET
				  EDW_TRAN_CHECK=CASE WHEN TRANSACTION_NOTE NOT IN ('Deductible - Defense','Deductible - Indemnity','Deductible - Medical')
				                       AND TRANSACTIONTYPE NOT IN ('Indemnity Deductible Recovery','Defense Deductible Recovery','Medical Deductible Recovery',
									                               'Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)',
																   'Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)') 
									   OR CLM_TXN_HDR LIKE 'DCRA%' THEN '' ELSE 'DED/REC' END
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate


			UPDATE TDS
			set Payee = pay.be_id
			from EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			inner join EDW_PREPROD.dbo.MAP_PAYEE PAY ON TDS.payee=PAY.PAYEE_CD collate database_default AND PAY.END_DATE='12/31/9999'
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate


			--- CLAIM_USER

			update TDS
			set CLAIM_USER = clmusr.be_id
			from EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			inner join EDW_PREPROD.dbo.ATT_CLM_USR CLMUSR ON TDS.CLAIM_USER = CLMUSR.CLM_USR_CD collate database_default  AND CLMUSR.END_DATE='12/31/9999' 
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate

			-- CLAIM_PAYMENT_AUTHORISER
			UPDATE TDS
			set CLAIM_PAYMENT_AUTHORISER = AUTHBY.be_id
			from EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			inner join EDW_PREPROD.dbo.ATT_CLAIM_PAYMENT_AUTHORI AUTHBY ON TDS.CLAIM_PAYMENT_AUTHORISER=AUTHBY.CLAIM_PAYMENT_AUTHORISER_ collate database_default  AND AUTHBY.END_DATE='12/31/9999'
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate


			-- Transaction insured code update
			UPDATE TDS
			SET TRANSACTION_INS_CD='NUIC'
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND TRANSACTION_INS_CD='AWNAC'
			      
			UPDATE TDS
			SET TRANSACTION_INS_CD='DSI'
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND TRANSACTION_INS_CD='AWSLIC'

			UPDATE TDS
			SET TRANSACTION_INS_CD='DNA'
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND TRANSACTION_INS_CD='AWSIC'


			-- Fix subro/salvage records to the proper signage
			UPDATE TDS
			SET TRAN_AMT_USD=TRAN_AMT_USD * -1,
			    TRAN_AMT=TRAN_AMT * -1,
			    MVMT_AMT_USD=TRAN_AMT_USD * -1,
			    MVMT_AMT=TRAN_AMT * -1
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND TRANSACTIONTYPE IN ('Defense Subro/Salvage','Indemnity Subro/Salvage','LAE Subro/Salvage','Medical Subro/Salvage')
			  AND EDW_TRAN_CHECK<>'DED/REC' 

			UPDATE TDS
			SET TRAN_AMT_USD=TRAN_AMT_USD * -1,
			    TRAN_AMT=TRAN_AMT * -1
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND TRANSACTIONTYPE IN ('Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)',
			                          'Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)') 
			  AND EDW_TRAN_CHECK='DED/REC' 

			UPDATE TDS
			SET CLM_TXN_ASLOB = RIGHT(CLM_TXN_ASLOB ,LEN(CLM_TXN_ASLOB) - 1)
			FROM  EDW_STAGING.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
			  AND LEFT(CLM_TXN_ASLOB , 1) = '0' AND CLM_TXN_ASLOB<>'0'

-- Begin Surety ICP logic as per Jim Paulhus  -- Gray added July 19, 2016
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
			TRANSACTIONICP='0'
		FROM
			EDW_Staging.dbo.TDS_CLAIM_DRW TDS
			  inner join EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.be_id AND MT.END_DATE='12/31/9999'
			  inner join #tmpICP_Surety IcpFix ON TDS.TRANSACTION_REF=IcpFix.PolicyNumber COLLATE database_default
		WHERE MT.K2PERIOD_OF_TIME >= @vdtCloseDate
		AND TDS.TRANSACTION_INS_CD IN ('AWAU','NUIC','AWRE','DNA','DSI', 'CIC', 'CSIC', 'PRIC', 'GAIC')

-- End of Surety ICP fix


		UPDATE RDC
		SET RDC.REPORTING_DAY = n_rp.BE_ID
		FROM EDW_Staging.dbo.TDS_CLAIM_DRW RDC
			INNER JOIN EDW_PREPROD.dbo.MAP_TIME TD
				ON TD.BE_ID = RDC.TRANSACTION_DATE_DAY
			INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT
				ON MT.BE_ID = RDC.TRANSACTION_DATE_DAY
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
			  AND RDC.TRANSACTION_DATE_DAY != n_mt.BE_ID
              AND RDC.PAYMENT_AUTH_DATE >= @vdtCloseDate;
		
	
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

