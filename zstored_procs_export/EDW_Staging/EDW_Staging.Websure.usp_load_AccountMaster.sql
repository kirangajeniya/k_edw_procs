-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_AccountMaster


--EXEC Websure.usp_load_AccountMaster
--SELECT * FROM Websure.AccountMaster
--SELECT MNR_AC_TYPE_CD, COUNT(*) FROM Websure.AccountMaster GROUP BY MNR_AC_TYPE_CD ORDER BY MNR_AC_TYPE_CD
--SELECT MNR_AC_TYPE_CD, COUNT(*) FROM FGEN.AccountMaster GROUP BY MNR_AC_TYPE_CD ORDER BY MNR_AC_TYPE_CD

--SELECT DISTINCT AccountMaster FROM Websure.TDS_Account WHERE AccountMaster NOT IN (SELECT ACCT_MST_CD FROM Websure.AccountMaster) ORDER BY AccountMaster
--SELECT * FROM AW_STG.websure.qryEDW_Account WHERE AccountCode IN ('WEBABBEY')
--EXEC Websure.usp_load_TDS_Account

CREATE PROCEDURE [Websure].[usp_load_AccountMaster]
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 

        BEGIN TRANSACTION; 

        /*delete table before load*/
		TRUNCATE TABLE EDW_Staging.Websure.AccountMaster;

        INSERT  INTO EDW_Staging.Websure.AccountMaster
                ( ACCT_MST_CD ,
                  ACCT_MST_NAME ,
                  ACCT_CD ,
                  SUB_ACCT_CD ,
                  MJR_AC_TYPE_CD ,
                  MNR_AC_TYPE_CD ,
                  ACCT_BRANCH_CD
                )
                --this table should include brokers and banks
                SELECT
                        ( CASE WHEN AccountCode IS NULL THEN '-9999'
                               WHEN AccountCode = '' THEN '-9999'
                               --WHEN AccountCode = 'AW' THEN '-9999'  -- WHY?
                               WHEN LEN(AccountCode) > 7
                               THEN LEFT(AccountCode, 10)
                               ELSE 'WEB' + AccountCode
                          END ) AS [ACCT_MST_CD] ,
                        AccountName AS [ACCT_MST_NAME] ,
                        CASE AccountGroupCode
                          WHEN 'BANK' THEN '10803'
                          WHEN 'BROKER' THEN '14001'
                          WHEN 'AWEBROKER' THEN '14001'
                          WHEN 'COMMISSION' THEN '14001'
                          WHEN 'INSURERS' THEN '14001'
                          WHEN 'WRITEOFF' THEN '52008'
                        END AS [ACCT_CD] ,
                        '-9999' AS [SUB_ACCT_CD] ,
                        'B/S' AS [MJR_AC_TYPE_CD] ,
                        CASE AccountGroupCode
                          WHEN 'BANK' THEN 'BNK'
                          WHEN 'BROKER' THEN 'BRK'
                          WHEN 'AWEBROKER' THEN 'BRK'
                          WHEN 'COMMISSION' THEN 'BRK'
                          WHEN 'INSURERS' THEN 'THP'
                          WHEN 'WRITEOFF' THEN 'BNK'  -- Changed this from WOF to BNK to get the accounting treatments working.
                        END AS [MNR_AC_TYPE_CD] ,
                        'LONDON' AS [ACCT_BRANCH_CD]
                FROM    AW_STG.websure.qryEDW_Account a
                WHERE   a.AccountGroupCode IN ( 'BANK', 'BROKER', 'AWEBROKER', 'WRITEOFF', 'COMMISSION', 'INSURERS' )
                        AND a.StatusCodeName NOT LIKE 'Cancelled%'

         --we want to include SOME clients but not all (there are too many)
         --so only inlclude those that are in the transactions table

INSERT  INTO EDW_Staging.Websure.AccountMaster
                ( ACCT_MST_CD ,
                  ACCT_MST_NAME ,
                  ACCT_CD ,
                  SUB_ACCT_CD ,
                  MJR_AC_TYPE_CD ,
                  MNR_AC_TYPE_CD ,
                  ACCT_BRANCH_CD
                )
                SELECT DISTINCT
                        ( CASE WHEN a.AccountCode IS NULL THEN '-9999'
                               WHEN a.AccountCode = '' THEN '-9999'
                               --WHEN AccountCode = 'AW' THEN '-9999'  -- WHY?
                               WHEN LEN(a.AccountCode) > 7
                               THEN LEFT(a.AccountCode, 10)
                               ELSE 'WEB' + a.AccountCode
                          END ) AS [ACCT_MST_CD] ,
                        a.AccountName AS [ACCT_MST_NAME] ,
                        CASE a.AccountGroupCode
                          WHEN 'BANK' THEN '10803'
                          WHEN 'BROKER' THEN '14001'
                          WHEN 'AWEBROKER' THEN '14001'
                          WHEN 'COMMISSION' THEN '14001'
                          WHEN 'CLIENT' THEN '14001'
                          WHEN 'INSURERS' THEN '14001'
                          WHEN 'WRITEOFF' THEN '52008'
                        END AS [ACCT_CD] ,
                        '-9999' AS [SUB_ACCT_CD] ,
                        'B/S' AS [MJR_AC_TYPE_CD] ,
                        CASE AccountGroupCode
                          WHEN 'BANK' THEN 'BNK'
                          WHEN 'BROKER' THEN 'BRK'
                          WHEN 'AWEBROKER' THEN 'BRK'
                          WHEN 'COMMISSION' THEN 'BRK'
                          WHEN 'CLIENT' THEN 'THP'
                          WHEN 'INSURERS' THEN 'THP'
                          WHEN 'WRITEOFF' THEN 'BNK'  -- Changed this from WOF to BNK to get the accounting treatments working.
                        END AS [MNR_AC_TYPE_CD] ,
                        'LONDON' AS [ACCT_BRANCH_CD]
                FROM    AW_STG.websure.qryEDW_Account a
                JOIN     AW_STG.websure.qryEDW_NLTransactions nlt
                ON nlt.AccountCode = a.AccountCode
                WHERE a.AccountCode LIKE 'C%'
                AND a.AccountCode NOT IN (SELECT REPLACE(ACCT_MST_CD, 'WEB', '') FROM EDW_Staging.Websure.AccountMaster)
                AND a.AccountGroupCode IN ( 'CLIENT')
                AND a.StatusCodeName NOT LIKE 'Cancelled%'


--SELECT * FROM    AW_STG.websure.qryEDW_Account WHERE AccountCode = 'C044253'
--SELECT * FROM    AW_STG.websure.qryEDW_Account WHERE AccountCode LIKE 'C%'
--SELECT * FROM    AW_STG.websure.qryEDW_NLTransactions WHERE AccountCode LIKE 'C%'

--SELECT * FROM EDW_Staging.Websure.AccountMaster WHERE ACCT_MST_NAME LIKE '%EUR%'
--SELECT * FROM EDW_Staging.Websure.AccountMaster WHERE ACCT_MST_CD LIKE 'WEBC%'
--update for euro bank account
UPDATE EDW_Staging.Websure.AccountMaster SET ACCT_CD = '10801' WHERE ACCT_MST_CD = 'AWEURBANK' AND ACCT_CD = '10803'
UPDATE EDW_Staging.Websure.AccountMaster SET ACCT_CD = '10808' WHERE ACCT_MST_CD = 'AWEUSDBANK' AND ACCT_CD = '10803'

/* SF-47 : SnGaikwad - Added code to update ACCT_CD for newly added account code */
UPDATE EDW_Staging.Websure.AccountMaster SET ACCT_CD = '10812' WHERE ACCT_MST_CD = 'IREUSDBANK' AND ACCT_CD = '10803'
UPDATE EDW_Staging.Websure.AccountMaster SET ACCT_CD = '10813' WHERE ACCT_MST_CD = 'IREEURBANK' AND ACCT_CD = '10803'

--AW is an insurer, but is us, so it goes in as Revenue
UPDATE EDW_Staging.Websure.AccountMaster SET MNR_AC_TYPE_CD = 'REV'
, MJR_AC_TYPE_CD = 'P&L'  -- 22/11/2018 change from B/S to P%L
 WHERE ACCT_MST_CD IN ('WEBAW', 'WEBUWACC1') AND MNR_AC_TYPE_CD = 'THP'

--Set the account code for Abbey, Argo & ARAG (Apr 2021)
UPDATE EDW_Staging.Websure.AccountMaster SET acct_cd = '23108', MJR_AC_TYPE_CD = 'P&L' WHERE ACCT_MST_CD IN ('WEBARGO', 'WEBABBEY','WEBARAG')

--SELECT * FROM    AW_STG.websure.qryEDW_Account WHERE AccountName = 'Allied World Assurance Company (Europe) Dac'--AccountCode IS NULL
               SELECT @vn_rows_processed = COUNT(*) FROM EDW_Staging.Websure.AccountMaster

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
