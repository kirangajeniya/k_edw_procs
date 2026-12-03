-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_AGED_PREMIUM_RECOVERY



CREATE     PROCEDURE [dbo].[usp_load_LOOKUP_AGED_PREMIUM_RECOVERY]

AS
	/*************************************************************************************************************************************
	**	**		Name:	dbo.usp_load_LOOKUP_AGED_PREMIUM_RECOVERY
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_AGED_PREMIUM_RECOVERY.
	
				Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	
	**		26Jul2024	Pratik A.		Initial Version, Created this new SP for [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECOVERY] Lookup table creation as a part of SF-178 ticket
	**************************************************************************************************************************************/

SET NOCOUNT ON; 
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED  ;


					DECLARE 
						@vdtCloseDate DATETIME ,  
						@monthEndDate DATETIME,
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

			
					DROP TABLE IF EXISTS #ceded_claims
					DROP TABLE IF EXISTS #policy_data
					DROP TABLE IF EXISTS #allocated


					SELECT mpr.PLCY_CD AS CEDEDPOLICYCODE, MPR.PLCY,
								MAX(mpr.PLCY_NAME) AS CEDEDPOLICY,
								mpr.PLCY_TYPE_NAME,
								MAX(mpr.INCEPT__1) AS INCEPTION_DATE,
								MAX(mpd.PLCY_CD) AS PLCY_CD,
								MAX(rdu.accounting_period_date) as accounting_period_date ,
								rdu.TRANS_REF1,
								aoc.ORIG_CURR_CD AS ORIGINALCURRENCY,		
								SUM(rdu.AUTH_CLM_PD_RI) AS CEDED_LOSS,
								SUM(rdu.CEDED_LAE) AS CEDED_LAE,		
								SUM(rdu.AUTH_CLM_PD_RIUSD) AS CEDED_LOSS_USD,
								SUM(rdu.CEDED_LAE_USD) AS CEDED_LAE_USD,
								SUM(rdu.AUTH_CLM_PD_RI*rdu.RPTCURR1) AS CEDED_LOSS_RPT,
								SUM(rdu.CEDED_LAE*rdu.RPTCURR1) AS CEDED_LAE_RPT,
								SUM(rdu.TOT_UNALLOCATED_USD) AS TOT_UNALLOCATED_USD,
								CASE WHEN rdu.source_key = 5 THEN 'PSG'
								WHEN rdu.source_key = 6 THEN 'PLB'
								WHEN rdu.source_key = 7 THEN 'PHK' END+SUBSTRING(rdu.TRANS_REF1,CHARINDEX('_',rdu.TRANS_REF1,9)+1,10) AS ACCT_MSTR,
								MAX(rdu.TRANSACTION_DATE) TRANSACTION_DATE,
								MAX(mpd.UW__1) AS [UNDERWRITING YEAR],
								MAX(mpd.BRKR_CTRY) BRKR_CTRY,
								MAX(mpd.ASSRD_CTRY) ASSRD_CTRY,
								MAX(rdu.SETTL_DUE_DT) AS SETTLEMENTDUE_DATE,
								MAX(rdu.L02) AS L02,
								MAX(LEFT(rdu.L10,3) ) AS L10,
								rdu.GD1,
								rdu.L01,
								MAX(rdu.GD8) AS GD8,			
								MAX(rdu.L03) AS L03,
								MAX(rdu.L04) AS L04,
								MAX(rdu.L05) AS L05,
								MAX(rdu.L06) AS L06,
								MAX(rdu.L07) AS L07,
								MAX(rdu.L08) AS L08,
								MAX(rdu.L09) AS L09,			
								MAX(rdu.MBU) AS MBU,
								rdu.source_key,
								LKP.Bank_Loan_Reference_Number,
								LKP.MIP_Premium_Payment_Method,
								MAP_PARTICIPANT.PART_CD  as  Participant_Name_Code
					INTO #ceded_claims
					FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
							INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE  LKP  ON LKP.[policy]=cast(mpd.PLCY_NBR as varchar(32))
							INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH(NOLOCK) ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
							INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce WITH(NOLOCK) ON mce.BE_ID = rdu.CLM_SECT_OID
							INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc WITH(NOLOCK) ON aoc.BE_ID = rdu.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
							LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
							LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT
							ON (rdu.PART_OID = MAP_PARTICIPANT.BE_ID)
					WHERE	rdu.source_key IN (5,6,7)
					AND rdu.GD1 = 'PREMIUM'
		
					AND NOT EXISTS (SELECT 1 
									FROM  EDW_PREPROD.dbo.PREMIUM_AR_AP_FULLYALLOCATED AS pf 
									WHERE pf.source_key IN (5,6,7)
									AND pf.DATAGROUP = 'Claims'
									AND rdu.TRANS_REF1  = pf.TRANS_REF1 COLLATE DATABASE_DEFAULT
									)
							AND rdu.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
									AND rdu.GROSS_RI_OID = '486618'
									AND rdu.JRNL_OID = '486660'
							AND (rdu.AUTH_CLM_PD_RI != 0 OR rdu.CEDED_LAE != 0.00)
									AND ISNULL(rdu.is_procede,0) = 0
					GROUP BY mpr.PLCY_CD,
							mpr.PLCY_TYPE_NAME,
							rdu.TRANS_REF1,
							aoc.ORIG_CURR_CD,
							rdu.source_key, 
							rdu.GD1, 
							rdu.L01, 
							MPR.PLCY,
							LKP.Bank_Loan_Reference_Number,
							LKP.MIP_Premium_Payment_Method,
							MAP_PARTICIPANT.PART_CD
					HAVING ( SUM(rdu.AUTH_CLM_PD_RI) <> 0 OR SUM(rdu.CEDED_LAE) <>  0 )				
					option (recompile)

					CREATE NONCLUSTERED INDEX IX_PLCY ON #ceded_claims(PLCY) INCLUDE (PLCY_CD,CEDEDPOLICY);


					SELECT	mpd.PLCY_CD,mpd.BRKR_CD,mpd.BRKR_LEGAL_NM,mpd.PLCY_SECT_CD
					INTO #policy_data
					FROM	EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)
					WHERE	mpd.policy_source = 'PREMIUM'
							AND mpd.BRANCH_CD = 
		
								CASE WHEN ( mpd.source_key = 5) THEN 'SINGAST'
									 WHEN ( mpd.source_key = 6) THEN 'LABUAN'
									 WHEN ( mpd.source_key = 7) THEN 'HNGKAST'
								END
							AND mpd.PLCY_SECT_CD = 'NOOID'
							AND EXISTS (SELECT 1 FROM #ceded_claims cc WHERE cc.PLCY_CD = cc.PLCY_CD)

					CREATE NONCLUSTERED INDEX IX_PLCY ON #policy_data(PLCY_SECT_CD) INCLUDE (PLCY_CD,BRKR_CD,BRKR_LEGAL_NM);

					SELECT	
							a.TRANS_REF2,
							a.ORIG_CURR_CD,
							SUM(a.CLSD_AMT_ORIG) CLSD_AMT_ORIG,
							SUM(a.CLSD_AMT_USD) CLSD_AMT_USD,
							SUM(a.CLSD_AMT_RPT) CLSD_AMT_RPT
					INTO #allocated
					FROM

							(SELECT  
									rda.TRANS_REF2 AS TRANS_REF2,
									aoc.ORIG_CURR_CD AS ORIG_CURR_CD,
									CONVERT(MONEY,rda.CLSD_AMT_ORIG) CLSD_AMT_ORIG,
									CONVERT(MONEY,rda.CLSD_AMT_USD) CLSD_AMT_USD,
									CONVERT(MONEY,rda.CLSD_AMT_ORIG*rda.RPTCURR1) CLSD_AMT_RPT
							FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT as rda WITH(NOLOCK)
									INNER JOIN EDW_PREPROD.dbo.ATT_JRNL AS aj	WITH(NOLOCK)	ON aj.BE_ID = rda.JRNL_OID AND aj.END_DATE = '9999-12-31'
									INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS aoc WITH(NOLOCK) ON aoc.BE_ID = rda.ORIG_ORIG_CURR_OID AND aoc.END_DATE = '9999-12-31'
							WHERE	rda.source_key IN (5,6,7)
									AND rda.accounting_period_date BETWEEN '2015-04-01' AND @vdt_partition_date
									AND aj.JRNL_CD = '2'
									AND rda.TransDesc = 'Match_Claims'
		
							) a
							GROUP BY a.ORIG_CURR_CD,a.TRANS_REF2

					DELETE 
					FROM	[EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECOVERY]
					WHERE	MonthEndDate = @monthEndDate


					INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_AGED_PREMIUM_RECOVERY]
					SELECT	pd.source_key,
							IIF(pd.CEDEDPOLICYCODE = '-9999' , pd.CEDEDPOLICYCODE,  SUBSTRING(pd.CEDEDPOLICYCODE,4,25) ) AS CEDEDPOLICYCODE,
							pd.CEDEDPOLICY,
							pd.PLCY_TYPE_NAME AS CEDEDPOLICY_TYPE,
							pd.PLCY_CD AS POLICY_CODE,
							CONVERT(varchar(10),pd.INCEPTION_DATE,120) AS INCEPTION_DATE,
							IIF(p.BRKR_CD = '-9999' , p.BRKR_CD,  SUBSTRING(p.BRKR_CD,4,12) ) AS BROKER_CODE,
							p.BRKR_LEGAL_NM AS BROKER_NAME,
							IIF(am.ACCT_MSTR_CD = '-9999' , am.ACCT_MSTR_CD,  SUBSTRING(am.ACCT_MSTR_CD,4,12) ) AS ACCT_MSTR_CD,
							am.BE_NAME AS ACCOUNT_NAME,
							FORMAT(pd.ACCOUNTING_PERIOD_DATE,'yyyy/MM') AS ACCOUNTING_PERIOD_DATE,
							pd.TRANS_REF1,
							pd.ORIGINALCURRENCY,
							pd.CEDED_LOSS - pd.CEDED_LAE AS CEDED_LOSS,
							pd.CEDED_LAE AS CEDED_LAE,
							pd.CEDED_LOSS AS CEDED_LOSS_ALAE_PD,
							ta.ORIG_CURR_CD AS CASH_CURRENCY,
							ISNULL(ta.CLSD_AMT_ORIG,0)	AS CASH_ALLOCATED,
							ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_ORIG,0) AS UNALLOCATED_OC,
							ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_USD,0) AS UNALLOCATED_USD,
							CASE WHEN (pd.source_key = 5 ) THEN ISNULL(pd.CEDED_LOSS_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)    
							WHEN ( pd.source_key = 6) THEN ISNULL(pd.CEDED_LOSS_USD,0) + ISNULL(ta.CLSD_AMT_USD,0) 
							WHEN ( pd.source_key = 7 ) THEN ISNULL(pd.CEDED_LOSS_RPT,0) + ISNULL(ta.CLSD_AMT_RPT,0)
							END AS UNALLOCATED_RPTCURR,
							CASE WHEN  (pd.source_key = 5) THEN (ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='SGD'  THEN  1.00 ELSE IIF(pd.ORIGINALCURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)    
							WHEN ( pd.source_key = 6) THEN (ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='USD'  THEN  1.00 ELSE ex1.ExchangeRate END)    
							WHEN ( pd.source_key = 7) THEN (ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_ORIG,0))*(CASE WHEN pd.ORIGINALCURRENCY ='HKD'  THEN  1.00 ELSE IIF(pd.ORIGINALCURRENCY = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
							END AS "UNALLOCATED_RPTCURR_REVALUED",
							CONVERT(varchar(10),pd.TRANSACTION_DATE,120) AS TRANSACTION_DATE,
							pd.[UNDERWRITING YEAR],
							pd.BRKR_CTRY,
							pd.ASSRD_CTRY,
							CONVERT(varchar(10),pd.SETTLEMENTDUE_DATE,120) AS SETTLEMENTDUE_DATE,
							pd.MBU,
							pd.GD1,
							pd.GD8,
							pd.L01,	
							pd.L02,
							pd.L03,
							pd.L04,
							pd.L05,
							pd.L06,
							pd.L07,
							pd.L08,
							pd.L09,
							pd.L10,
							@monthEndDate AS MonthEndDate,
							pd.Bank_Loan_Reference_Number,
							pd.MIP_Premium_Payment_Method,
							pd.Participant_Name_Code,
							CASE  when DATEDIFF( DAY, EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) < 0 
							THEN DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE ) * -1 
							ELSE DATEDIFF( DAY,  EOMONTH(ACCOUNTING_PERIOD_DATE), SETTLEMENTDUE_DATE) * -1   
							end AS OVERDUEDAYS
					FROM	#ceded_claims pd
							LEFT JOIN #allocated AS ta ON ta.TRANS_REF2 = pd.TRANS_REF1 COLLATE DATABASE_DEFAULT
							LEFT JOIN #policy_data p ON p.PLCY_CD = pd.plcy_cd
							LEFT JOIN EDW_PREPROD.dbo.ATT_ACCT_MSTR_EDW AS am WITH(NOLOCK) ON am.ACCT_MSTR_CD = pd.ACCT_MSTR AND am.END_DATE = '9999-12-31'
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex WITH(NOLOCK) ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex.JoinMonth
							AND ex.ISOCode =  
									CASE WHEN ( pd.source_key = 5) THEN 'SGD' 
										 WHEN ( pd.source_key = 6) THEN 'MYR'
										 WHEN ( pd.source_key = 7) THEN 'HKD'
										END
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON FORMAT(DATEADD(MONTH,1,CAST(@vdt_partition_date AS DATETIME)),'yyyy/MM') = ex1.JoinMonth AND ex1.ISOCode = pd.ORIGINALCURRENCY  COLLATE DATABASE_DEFAULT
					WHERE    
									ROUND(ISNULL(pd.CEDED_LOSS,0) + ISNULL(ta.CLSD_AMT_ORIG,0),0) != 0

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
