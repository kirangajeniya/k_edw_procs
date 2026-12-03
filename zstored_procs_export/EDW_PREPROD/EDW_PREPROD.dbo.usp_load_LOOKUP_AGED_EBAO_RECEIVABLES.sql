-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGED_EBAO_RECEIVABLES



CREATE    PROC [dbo].[usp_load_LOOKUP_AGED_EBAO_RECEIVABLES]
AS

SET NOCOUNT ON; 
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED  ;


DECLARE 
			@vdtCloseDate DATETIME ,  
			@monthEndDate DATETIME,
			@acct_period DATE,
			@vs_user_message VARCHAR(8000) ,
			@vn_error INT ,
			@vn_error_severity INT ,
			@vn_error_state INT,
			@vs_process_name VARCHAR(100) ,
            @vn_last_processed_event_id BIGINT ,
            @vn_max_event_id BIGINT ,
            @vdt_process_start_datetime DATETIME ,
            @vdt_process_end_datetime DATETIME ,
            @vn_rows_processed BIGINT ,
            @vdt_data_datetime DATETIME ,
            @vs_object_name VARCHAR(50);
          
         SET @vn_error = 0
         SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
             + OBJECT_NAME(@@PROCID)
         SET @vn_rows_processed = 0
         SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
		BEGIN TRANSACTION

	/***********************************************************
			Get CloseDate for date prior to todays date
			************************************************************/


			SET @vdtCloseDate = (
			SELECT	TOP 1  Closedate
			FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END WITH(NOLOCK)
			WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WITH(NOLOCK) WHERE today  =  1)
			ORDER	BY CloseDate DESC);

			SET		@monthEndDate = @vdtCloseDate;

			/******************************************************************************************************************
			Determine if it's the Partition day of the current period. 
			*******************************************************************************************************************/
			DECLARE @vdt_partition_date DATETIME
 
			SELECT  @vdt_partition_date = current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL'
			--select EOMONTH(@monthEndDate)
			select @acct_period=CAST(YEAR(@monthEndDate) AS CHAR(4))+CASE WHEN LEN(CAST(MONTH(@monthEndDate) AS CHAR(2)))=1 THEN '0'+CAST(MONTH(@monthEndDate) AS CHAR(1)) ELSE CAST(MONTH(@monthEndDate) AS CHAR(2)) END+'01'
			--select @acct_period

			DROP TABLE IF EXISTS #LOOKUP_AGEDOUT_EBAO_RECEIVABLES  

;WITH	
gross_claims AS 
(
	SELECT	
                                MAX(mpd.PLCY_CD) AS PLCY_CD,
				mpd.BRKR_LEGAL_NM AS BROKER_NAME,
				mpd.BRKR_CD AS BROKER_CODE,
                                MAX(ISNULL(aam.ACCT_MSTR_CD,'-9999')) AS ACCOUNT_CODE,
	                        MAX(ISNULL(aam.be_name,'Uncoded')) AS ACCOUNT_NAME,
				rdu.accounting_period_date,
				rdu.TRANS_REF1  ,SUBSTRING(rdu.TRANSACTION_REFERENCE,1,CHARINDEX('-',rdu.TRANSACTION_REFERENCE,5)-1) AS TRANSACTION_REF
								, rdu.TRANS_REF2 AS Claim,
                                LKP.Bank_Loan_Reference_Number AS BANK_LOAN_NUMBER,
                                LKP.MIP_Premium_Payment_Method AS PAYMENT_METHOD,
				aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,
				SUM(rdu.AUTH_CLM_PD + rdu.LAE) AS GROSS_LOSS_ALAE_PD,
				SUM(rdu.AUTH_CLM_PD_USD + rdu.LAE_USD) AS GROSS_LOSS_ALAE_PD_USD,
				SUM((rdu.AUTH_CLM_PD * rdu.RPTCURR1) + (rdu.LAE * rdu.RPTCURR1)) AS GROSS_LOSS_ALAE_PD_RPT,
				rdu.source_key,
				MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
                                MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
		                MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
		                MAX(mpd.BRKR_CTRY) BRKR_CTRY,
		                MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
						MAX(rdu.MBU) AS MBU,
						MAX(rdu.L01) AS L01,
                                MAX(rdu.L02) AS L02,
                                MAX(LEFT(rdu.L10,3) ) AS L10 ,
								MAX(rdu.GD1) AS GD1 ,
										MAX(ISNULL(mpd.REASSRD_CODE,'Uncoded')) AS REASSRD_CODE,
			MAX(ISNULL(mpd.REASSRD_NAME,'Uncoded')) AS REASSRD_NAME,
			mpd.Sect_cd as Sect_cd,
            mpd.Sect_name as Sect_name,
			MAX(mpd.BRANCH_NAME) AS BRANCH_NAME,
			MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					MAX(rdu.L03) AS L03,
					MAX(rdu.L04) AS L04,
					MAX(rdu.L05) AS L05,
					MAX(rdu.L06) AS L06,
					MAX(rdu.L07) AS L07,
					MAX(rdu.L08) AS L08,
					MAX(rdu.L09) AS L09
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)	ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
                                 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(CASE WHEN CHARINDEX('_', mpd.plcy_nbr) > 0 THEN SUBSTRING(mpd.plcy_nbr,0, CHARINDEX('_', mpd.plcy_nbr)) ELSE mpd.plcy_nbr END as varchar(32))
				INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
                                LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  
								ON aam.ACCT_MSTR_CD = mpd.BRKR_CD AND aam.end_date = '9999-12-31'
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)

		WHERE	rdu.source_key = 17 
		AND rdu.MBU = CASE	WHEN ( BRANCH_NAME = 'AWAC Singapore Astra' ) THEN 'ASC'
											WHEN ( BRANCH_NAME = 'AWAC Labuan' ) THEN 'APC'
											WHEN ( BRANCH_NAME= 'AWAC HONG KONG Astra' ) THEN 'AHC'
											WHEN ( BRANCH_NAME = 'AWAC Sydney' ) THEN 'AUC' 
									END
				AND rdu.accounting_period_date BETWEEN '2022-01-01' AND @acct_period
				AND rdu.JRNL_OID = '486660'
				AND rdu.GROSS_RI_OID = '486622' 
				AND ISNULL(rdu.is_procede,0)=0
				AND RIGHT(rdu.trans_ref1,3) IN ('CRN','DRN','PIA')
		GROUP BY 
				mpd.BRKR_LEGAL_NM ,
				mpd.BRKR_CD ,
				rdu.accounting_period_date,
				rdu.TRANS_REF1 ,
				aoc.ORIG_CURR_CD,
				rdu.source_key,SUBSTRING(rdu.TRANSACTION_REFERENCE,1,CHARINDEX('-',rdu.TRANSACTION_REFERENCE,5)-1),
                                 LKP.Bank_Loan_Reference_Number ,
                                LKP.MIP_Premium_Payment_Method,
								rdu.TRANS_REF2,
								mpd.Sect_cd,
                                mpd.Sect_name,
								MAP_PARTICIPANT.PART_CD
								
								UNION
 
		SELECT	
                                MAX(mpd.PLCY_CD) AS PLCY_CD,
				mpd.BRKR_LEGAL_NM AS BROKER_NAME,
				mpd.BRKR_CD AS BROKER_CODE,
                                MAX(ISNULL(aam.ACCT_MSTR_CD,'-9999')) AS ACCOUNT_CODE,
	                        MAX(ISNULL(aam.be_name,'Uncoded')) AS ACCOUNT_NAME,
				rdu.accounting_period_date,
				rdu.TRANS_REF1  ,SUBSTRING(rdu.TRANSACTION_REFERENCE,1,CHARINDEX('-',rdu.TRANSACTION_REFERENCE,5)-1) AS TRANSACTION_REF
								, rdu.TRANS_REF2 AS Claim,
                                LKP.Bank_Loan_Reference_Number AS BANK_LOAN_NUMBER,
                                LKP.MIP_Premium_Payment_Method AS PAYMENT_METHOD,
				aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,
				SUM(rdu.AUTH_CLM_PD + rdu.LAE) AS GROSS_LOSS_ALAE_PD,
				SUM(rdu.AUTH_CLM_PD_USD + rdu.LAE_USD) AS GROSS_LOSS_ALAE_PD_USD,
				SUM((rdu.AUTH_CLM_PD * rdu.RPTCURR1) + (rdu.LAE * rdu.RPTCURR1)) AS GROSS_LOSS_ALAE_PD_RPT,
				rdu.source_key,
				MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
                                MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
		                MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
		                MAX(mpd.BRKR_CTRY) BRKR_CTRY,
		                MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
						MAX(rdu.MBU) AS MBU,
						MAX(rdu.L01) AS L01,
                                MAX(rdu.L02) AS L02,
                                MAX(LEFT(rdu.L10,3) ) AS L10 ,
								MAX(rdu.GD1) AS GD1 ,
										MAX(ISNULL(mpd.REASSRD_CODE,'Uncoded')) AS REASSRD_CODE,
			MAX(ISNULL(mpd.REASSRD_NAME,'Uncoded')) AS REASSRD_NAME,
			mpd.Sect_cd as Sect_cd,
            mpd.Sect_name as Sect_name,
			MAX(mpd.BRANCH_NAME) AS BRANCH_NAME,
			MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code,
					MAX(rdu.L03) AS L03,
					MAX(rdu.L04) AS L04,
					MAX(rdu.L05) AS L05,
					MAX(rdu.L06) AS L06,
					MAX(rdu.L07) AS L07,
					MAX(rdu.L08) AS L08,
					MAX(rdu.L09) AS L09
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)	ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
                                 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(MPD.PLCY_NBR as varchar(32))
				INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
                                LEFT JOIN EDW_PREPROD.dbo.att_acct_mstr_edw AS aam  
								ON aam.ACCT_MSTR_CD = mpd.BRKR_CD AND aam.end_date = '9999-12-31'
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)

		WHERE	rdu.source_key = 17 
		AND rdu.MBU = CASE	WHEN ( BRANCH_NAME = 'AWAC Labuan' ) THEN 'APC'  END
				AND rdu.accounting_period_date BETWEEN '2022-01-01' AND @acct_period
				AND rdu.JRNL_OID = '486660'
				AND rdu.GROSS_RI_OID = '486622' 
				AND ISNULL(rdu.is_procede,0)=0				
		GROUP BY 
				mpd.BRKR_LEGAL_NM ,
				mpd.BRKR_CD ,
				rdu.accounting_period_date,
				rdu.TRANS_REF1 ,
				aoc.ORIG_CURR_CD,
				rdu.source_key,SUBSTRING(rdu.TRANSACTION_REFERENCE,1,CHARINDEX('-',rdu.TRANSACTION_REFERENCE,5)-1),
                                 LKP.Bank_Loan_Reference_Number ,
                                LKP.MIP_Premium_Payment_Method,
								rdu.TRANS_REF2,
								mpd.Sect_cd,
                                mpd.Sect_name,
								MAP_PARTICIPANT.PART_CD
),
 
  
allocated AS 
(
		SELECT		a.TRANS_REF1,
						a.TRANS_REF2,
						a.TRANSACTION_REFERENCE,
						--.ACCOUNT_CODE,
						a.ORIG_CURR_CD,--,A.ACCOUNT_NAME,
						SUM(a.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG,
						SUM(a.CLSD_AMT_USD) AS CLSD_AMT_USD,
						SUM(a.CLSD_AMT_RPT) AS CLSD_AMT_RPT
						
				FROM 
				(
						SELECT 
								aoc.ORIG_CURR_CD	AS ORIG_CURR_CD,
								rda.CLSD_AMT_ORIG	AS CLSD_AMT_ORIG,
								rda.CLSD_AMT_USD	AS CLSD_AMT_USD,
								rda.CLSD_AMT_ORIG * rda.RPTCURR1 AS CLSD_AMT_RPT,
								rda.TRANS_REF2		AS TRANS_REF2,rda.TRANS_REF1,
								rda.TRANSACTION_REFERENCE--,								aam.ACCT_MSTR_CD AS ACCOUNT_CODE ,aam.BE_NAME AS ACCOUNT_NAME
						FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda WITH(NOLOCK)
								INNER JOIN EDW_PREPROD.dbo.ATT_JRNL AS aj		ON aj.BE_ID = rda.JRNL_OID AND aj.END_DATE ='9999-12-31'
								INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
								 
						WHERE	rda.source_key = 17						
						--AND rda.MBU = CASE	WHEN ( BRANCHNAME = 'AWAC Singapore Astra' ) THEN 'ASC'
						--					WHEN ( BRANCH_NAME = 'AWAC Labuan' ) THEN 'APC'
						--					WHEN ( BRANCH_NAME= 'AWAC HONG KONG Astra' ) THEN 'AHC'
						--					WHEN ( BRANCH_NAME = 'AWAC Sydney' ) THEN 'AUC' 
						--			END
								AND rda.accounting_period_date BETWEEN '2022-01-01' AND @acct_period
								AND aj.JRNL_CD = '1' 
								AND ISNULL(rda.is_procede,0)=0
						 
				) a
				GROUP BY a.TRANS_REF1,
						a.TRANS_REF2,
						a.TRANSACTION_REFERENCE,
						--a.ACCOUNT_CODE,A.ACCOUNT_NAME,
						a.ORIG_CURR_CD)
 ,
policy_data_grosslossses AS 
(
		SELECT	mpd.PLCY_CD,mpd.BRKR_CD,mpd.BRKR_LEGAL_NM,mpd.INCEPT__1,mpd.EXP__1, mpd.ASSRD_NAME AS ASSURED_NAME
		FROM	EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)
		WHERE	mpd.policy_source = 'PREMIUM' 
				AND mpd.BRANCH_CD = CASE	WHEN ( BRANCH_NAME = 'AWAC Singapore Astra' ) THEN 'SINGAST'
											WHEN ( BRANCH_NAME = 'AWAC Labuan' ) THEN 'LABUAN'
											WHEN ( BRANCH_NAME= 'AWAC HONG KONG Astra' ) THEN 'HNGKAST'
											WHEN ( BRANCH_NAME = 'AWAC Sydney' ) THEN 'AUS' 
									END
				AND mpd.PLCY_SECT_CD = 'NOOID'
				AND EXISTS (SELECT 1 FROM gross_claims cc WHERE cc.PLCY_CD = cc.PLCY_CD)
)
--output
--unallocated gross premiums +
--unallocated gross losses +
--unallocated cash +
--unallocated misc
  
SELECT	
		p.PLCY_CD,
		IIF(p.BRKR_CD = '-9999' , p.BRKR_CD,  SUBSTRING(p.BRKR_CD,4,15) ) AS BROKER_CODE,
		p.BRKR_LEGAL_NM AS BROKER_NAME, 
                p.ASSURED_NAME,
		p.INCEPT__1 AS INCEPTIONDATE,
		p.EXP__1 AS EXPIRYDATE,
		FORMAT(pd.accounting_period_date,'yyyy/MM')  AS ACCOUNTING_PERIOD_DATE,
         pd.Claim AS TRANS_REF1,TRANSACTION_REF,
		IIF(pd.ACCOUNT_CODE = '-9999' , pd.ACCOUNT_CODE,  SUBSTRING(pd.ACCOUNT_CODE,4,15) ) AS ACCOUNT_CODE, 
		pd.ACCOUNT_NAME AS ACCOUNT_NAME,
		 REASSRD_CODE,
		 REASSRD_NAME,
		pd.ORIGINALCURRENCY,
		0 AS PREMIUM,
	    0 AS COMMISSION,
	    0 AS BROKERAGE,
        0 AS GST_PREM,
        0 as GST_COMM,
	    0 AS NET_PREMIUM,
	    pd.GROSS_LOSS_ALAE_PD AS GROSS_LOSS_ALAE_PD,
		0	AS CASH,
		ISNULL(ta.CLSD_AMT_ORIG,0) AS CASH_ALLOCATED,
		ISNULL(ta.ORIG_CURR_CD,'') AS CASH_CURRENCY,
		ISNULL(pd.GROSS_LOSS_ALAE_PD,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED, 
		CASE WHEN pd.source_key IN (17) AND MBU <> 'apc' THEN ISNULL(pd.GROSS_LOSS_ALAE_PD_RPT,0)+ ISNULL(ta.CLSD_AMT_RPT,0) 
                WHEN pd.source_key IN (17) AND MBU = 'apc' THEN ISNULL(pd.GROSS_LOSS_ALAE_PD_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) 
		END  AS UNALLOCATED_RPTCURR,
        (ISNULL(pd.GROSS_LOSS_ALAE_PD,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.source_key = 17 AND MBU='ASC' AND pd.ORIGINALCURRENCY ='SGD'  THEN  1.00 
																												   WHEN pd.source_key = 17 AND MBU='APC' AND pd.ORIGINALCURRENCY ='USD'  THEN  1.00
																									               WHEN pd.source_key = 17 AND MBU='APC' AND pd.ORIGINALCURRENCY <>'USD'  THEN  ex1.ExchangeRate
																												   WHEN pd.source_key = 17 AND MBU='AHC' AND pd.ORIGINALCURRENCY ='HKD'  THEN  1.00 
																												   WHEN pd.source_key = 17 AND MBU='AUC' AND pd.Originalcurrency = 'AUD' THEN 1.00
																												   ELSE IIF(pd.ORIGINALCURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END) 
		 AS UNALLOCATED_RPTCURR_REVALUED,
		CONVERT(VARCHAR(10),pd.TRANSACTION_DATE,120) AS TRANSACTION_DATE,
		CONVERT(varchar(10),pd.SETTLEMENTDUE_DATE,120) AS SETTLEMENTDUE_DATE,
		pd.[UNDERWRITING YEAR],
		pd.BRKR_CTRY,
		pd.ASSRD_CTRY, 	
                pd.L02,
                pd.L10,
pd.BANK_LOAN_NUMBER,
pd.PAYMENT_METHOD,

				pd.GD1,
				pd.Sect_cd,
                pd.Sect_name,
		'Gross Losses' AS DATAGROUP,
		@monthEndDate AS [MonthEndDate],
		pd.Participant_Name_Code,
		pd.L01,
		pd.L03,
		pd.L04,
		pd.L05,
		pd.L06,
		pd.L07,
		pd.L08,
		pd.L09
		INTO #LOOKUP_AGEDOUT_EBAO_RECEIVABLES
FROM	gross_claims pd
		LEFT JOIN policy_data_grosslossses p ON p.PLCY_CD = pd.PLCY_CD COLLATE DATABASE_DEFAULT
		LEFT JOIN allocated AS ta ON 
					--ta.TRANS_REF1 = pd.TRANS_REF1 AND ta.TRANS_REF2 = pd.Claim AND  
					ta.TRANSACTION_REFERENCE = pd.TRANSACTION_REF COLLATE DATABASE_DEFAULT 

		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex 
				ON FORMAT(DATEADD(MONTH,1,CAST(@acct_period AS DATETIME)),'yyyy/MM') = ex.JoinMonth 				
				AND ex.ISOCode =  CASE WHEN ( BRANCH_NAME = 'AWAC Singapore Astra' ) THEN 'SGD' 
				WHEN ( BRANCH_NAME= 'AWAC Labuan' ) THEN 'MYR'
				WHEN ( BRANCH_NAME= 'AWAC HONG KONG Astra' ) THEN 'HKD'
				WHEN ( BRANCH_NAME = 'AWAC Sydney' ) THEN 'AUD'
				-- WHEN ( BRANCH_NAME= 'AWAC Brisbane' ) THEN 'AUD'
				END
				
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@acct_period AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = pd.ORIGINALCURRENCY COLLATE DATABASE_DEFAULT
WHERE	
		ROUND ( ISNULL(pd.GROSS_LOSS_ALAE_PD,0) + ISNULL(ta.CLSD_AMT_ORIG,0) ,0 ) != 0
 
			DELETE 
			FROM	[EDW_PREPROD].[dbo].[LOOKUP_AGED_EBAO_RECEIVABLES]
			WHERE	[MonthEndDate]  = @monthEndDate


			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_AGED_EBAO_RECEIVABLES] 
			SELECT * FROM 	#LOOKUP_AGEDOUT_EBAO_RECEIVABLES
			

		/*Gather info for etl_controller*/
     			
             SET @vn_rows_processed = ROWCOUNT_BIG()
             SET @vn_last_processed_event_id = SCOPE_IDENTITY()
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
             SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                               @vn_max_event_id)
                                              
             SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                            FROM     etl.dbo.DAY
                                            WHERE    today = 1
                                          )    
      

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
                     ROLLBACK TRANSACTION;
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
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

SET ANSI_NULLS ON

