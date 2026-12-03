-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_BANK_TRANSACTIONS


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_BANK_TRANSACTIONS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_BANK_TRANSACTIONS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_BANK_TRANSACTIONS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_GENIUS_BANK_TRANSACTIONS;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_BANK_TRANSACTIONS
                ( InsurerCode ,
                  BranchCode ,
                  OrginalCurrencyCode ,
                  E5M1CD ,
                  NLPCCD ,
                  TransactionDate ,
                  EntryDate ,
                  AccountingPeriod ,
                  JournalNumber ,
                  StatsLedgerSequence ,
                  ChequeNumber ,
                  JournalDescription ,
                  JournalStatus ,
                  Amount ,
                  PostingLevel ,
                  OurRef ,
                  AccountCode ,
                  AccountName ,
                  AssuredCode ,
                  AssuredName ,
                  CurrencyCode ,
                  AllocationNo ,
                  AllocationStatus ,
                  EnteredUser ,
                  UserName ,
                  CashJournalTypeCode ,
                  BankAcct ,
                  BankDesc ,
                  BankDesc1 ,
                  TransactionExchangeRateToUSD ,
                  ExchangeRateToUSD ,
                  ExchangeRateToSGD ,
                  Amount_ConvertedtoSGD ,
                  ExchangeRateToHKD ,
                  Amount_ConvertedtoHKD
                )
                SELECT  BLCNCD COLLATE Latin1_General_CI_AI AS InsurerCode ,
                        BLMABN COLLATE Latin1_General_CI_AI BranchCode ,
                        moc1.ORIG_CURR_CD OrginalCurrencyCode ,
                        zse5.E5M1CD ,
                        NLPCCD ,
                        EDW_Staging.dbo.udfOconv(E5FGTD) TransactionDate ,
                        EDW_Staging.dbo.udfOconv(E5DJD1) AS EntryDate ,
                        CASE WHEN ( LEN(E5SQTX) <> 5
                                    OR E5SQTX IS NULL
                                  ) THEN '1900/01'
                             ELSE '20' + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                   2, 2) + '/'
                                  + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX), 4,
                                              2)
                        END AS AccountingPeriod ,
                        NLMVNB AS JournalNumber ,
                        CONVERT(VARCHAR(10), HFMINB) COLLATE Latin1_General_CI_AI AS StatsLedgerSequence ,
                        HFB324 AS ChequeNumber ,
                        NLTDTX AS JournalDescription ,
                        CASE NLT0ST
                          WHEN '' THEN 'Uncoded'
                          WHEN '0' THEN 'Incomplete'
                          WHEN '1' THEN 'Complete'
                          WHEN '2' THEN 'Awaiting Authorisation'
                          WHEN '3' THEN 'Awaiting Update'
                          WHEN '4' THEN 'Suspend'
                          WHEN '5' THEN 'Cancelled'
                          WHEN '6' THEN 'Allocations Pending'
                          WHEN '7' THEN 'Balance Error'
                        END AS JournalStatus ,
                        HFAMBT AS Amount ,--BatchCurrencyAmount
                        NLTZST AS PostingLevel , --Audit/StmtNo
                        zse5.E5TAQR AS OurRef ,
                        BLMHCD COLLATE Latin1_General_CI_AI AS AccountCode ,
                        Broker.[NANANM] AS AccountName ,
                        E5N1CD COLLATE Latin1_General_CI_AI AS AssuredCode ,
                        znna_assrd.[NANANM] AS AssuredName ,
                        moc.ORIG_CURR_CD AS CurrencyCode ,
                        statp.M4OOCD AllocationNo ,
                        IIF(HFT7ST = 0, 'No', 'Yes') AllocationStatus ,
                        NLB068 EnteredUser ,
                        [T8T8UN] UserName ,
                        NLB300 AS CashJournalTypeCode ,
                        BankAcct ,
                        BankDesc ,
                        BankDesc1 ,
                        zse5.E5TARN TransactionExchangeRateToUSD ,
                        lgc.ExchangeRate ExchangeRateToUSD ,
                        CASE WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'SGD'
                             THEN 1
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'USD'
                             THEN 1 / lgc_sgd.ExchangeRate
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'N/A'
                             THEN 0
                             ELSE ( lgc.ExchangeRate ) * ( 1
                                                           / lgc_sgd.ExchangeRate )
                        END ExchangeRateToSGD ,
                        CASE WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'SGD'
                             THEN ISNULL(HFAMBT, 0)
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'USD'
                             THEN ISNULL(HFAMBT, 0) * ( 1
                                                        / lgc_sgd.ExchangeRate )
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'N/A'
                             THEN 0
                             ELSE ISNULL(HFAMBT, 0) * ( lgc.ExchangeRate )
                                  * ( 1 / lgc_sgd.ExchangeRate )
                        END Amount_ConvertedtoSGD ,
                        CASE WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'HKD'
                             THEN 1
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'USD'
                             THEN 1 / lgc_hkd.ExchangeRate
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'N/A'
                             THEN 0
                             ELSE ( lgc.ExchangeRate ) * ( 1
                                                           / lgc_hkd.ExchangeRate )
                        END ExchangeRateToHKD ,
                        CASE WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'HKD'
                             THEN ISNULL(HFAMBT, 0)
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'USD'
                             THEN ISNULL(HFAMBT, 0) * ( 1
                                                        / lgc_hkd.ExchangeRate )
                             WHEN ISNULL(moc1.ORIG_CURR_CD, 'N/A') = 'N/A'
                             THEN 0
                             ELSE ISNULL(HFAMBT, 0) * ( lgc.ExchangeRate )
                                  * ( 1 / lgc_hkd.ExchangeRate )
                        END Amount_ConvertedtoHKD
                FROM    SRC_GENIUS_DB..ZAHFDF00_AccountingActivityDtl
                        INNER JOIN SRC_GENIUS_DB.dbo.ZANLDF00_AccountingActivityHdr ON HFMVNB = NLMVNB
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5 ON zse5.E5MINB = HFMINB
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster ON zse5.E5MPNB = BLMPNB
                        LEFT OUTER JOIN ( SELECT    ( BOTABL ) AS BOTABL ,
                                                    BNMSNA AS BankCode ,
                                                    BNB323 AS BankAcct ,
                                                    BNMRNA AS BankDesc ,
                                                    BNMQNA AS BankDesc1
                                          FROM      SRC_GENIUS_DB.dbo.ZABODF00_BankAccountLink link
                                                    INNER JOIN SRC_GENIUS_DB.[dbo].[ZABNDF00_BankAccount] acc ON link.BOOQCD = acc.BNOQCD
                                        ) bankAcc ON ZABLDF00_AccountMaster.BLMPNB = BOTABL
                        INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = NLPCCD COLLATE Latin1_General_CI_AI
                                                              AND moc.END_DATE = '12/31/9999'
                        INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc1 ON moc1.OLD_ORIG_CURR_CD = E5M1CD COLLATE Latin1_General_CI_AI
                                                              AND moc1.END_DATE = '12/31/9999'
                        LEFT OUTER JOIN SRC_GENIUS_DB.[dbo].[ZSM4DF00_StatisticsPostingAmount] statp ON E5MINB = statp.M4MINB
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name znna_assrd ON znna_assrd.NANACD = E5N1CD COLLATE Latin1_General_CI_AI
                        LEFT OUTER JOIN ( SELECT DISTINCT
                                                    [NANACD] ,
                                                    [NANANM]
                                          FROM      [SRC_GENIUS_DB].[dbo].[ZNNADF00_Name]
                                        ) Broker ON Broker.[NANACD] = BLMHCD
                        LEFT OUTER JOIN ( SELECT DISTINCT
                                                    [T8T8ID] ,
                                                    [T8T8UN]
                                          FROM      [SRC_GENIUS_DB].[dbo].[ZKT8DF00_User]
                                        ) Users ON [T8T8ID] = NLB068
                        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc ON lgc.ISOCode = moc1.ORIG_CURR_CD
                                                              AND lgc.JoinMonth = CASE
                                                              WHEN ( LEN(E5SQTX) <> 5
                                                              OR E5SQTX IS NULL
                                                              ) THEN '1900/01'
                                                              ELSE '20'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              2, 2) + '/'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              4, 2)
                                                              END
                        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_sgd ON lgc_sgd.ISOCode = 'SGD'
                                                              AND lgc_sgd.JoinMonth = CASE
                                                              WHEN ( LEN(E5SQTX) <> 5
                                                              OR E5SQTX IS NULL
                                                              ) THEN '1900/01'
                                                              ELSE '20'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              2, 2) + '/'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              4, 2)
                                                              END
                        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES lgc_hkd ON lgc_hkd.ISOCode = 'HKD'
                                                              AND lgc_hkd.JoinMonth = CASE
                                                              WHEN ( LEN(E5SQTX) <> 5
                                                              OR E5SQTX IS NULL
                                                              ) THEN '1900/01'
                                                              ELSE '20'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              2, 2) + '/'
                                                              + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                              4, 2)
                                                              END;

        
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

