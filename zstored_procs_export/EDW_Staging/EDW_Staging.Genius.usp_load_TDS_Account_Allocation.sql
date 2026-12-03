-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_TDS_Account_Allocation



CREATE   PROCEDURE  [Genius].usp_load_TDS_Account_Allocation
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		01/07/2021	CDA				Created the stored proc.This is the staging table for TDS_Account_Allocation
**								
**************************************************************************************************/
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

				DECLARE @source_key TINYINT;
				SELECT  @source_key = source_key
				FROM    Insight.dbo.sources
				WHERE   source_name = 'Genius';

				DECLARE @NumberOfdays int
				SET @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_genius_days_to_stage');

				TRUNCATE TABLE edw_staging.Genius.TDS_Account_Allocation

				INSERT INTO [EDW_Staging].Genius.TDS_Account_Allocation
                        ( [StatsLedgerSeq] ,
                          [StatsPostingAmtSeq] ,
                          [SettComp_CD] ,
                          [AllocNumber] ,
                          [AllocDate] ,
                          [AccountingPeriod] ,
                          [EntryUser_CD] ,
                          [EntryDate] ,
                          [KalidoTransactionDate] ,
                          [EntryTime] ,
                          [AllocMethod_CD] ,
                          [AllocSessSts_CD] ,
                          [AllocReversible] ,
                          [NarrativeGrp_CD] ,
                          [AllocSource_CD] ,
                          [ReverseAllocNum] ,
                          [AllocBalLevel_CD] ,
                          [PaidAmt_CD] ,
                          [AuditNum] ,
                          [GrossRI_CD] ,
                          [OrigCurr_CD] ,
                          [SettCurr_CD] ,
                          [AcctToBaseRate] ,
                          [AcctToBaseOper] ,
                          [OrigToBaseRate] ,
                          [OrigToBaseOper] ,
                          [SettToBaseRate] ,
                          [SettToBaseOper] ,
                          [OpenAmtUSD] ,
                          [OpenAmtOrig] ,
                          [OpenAmtSett] ,
                          [AllocAmtUSD] ,
                          [AllocAmtOrig] ,
                          [AllocAmtSett] ,
                          [SettXDiffAmtUSD]
                        )
                        SELECT  A.M4MINB AS StatsLedgerSeq  --Degenerate
                                ,
                                A.M4MQNB AS StatsPostingAmtSeq  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(LTRIM(RTRIM(A.M4CNCD)),
                                                              '-9999') --AS SettComp_CD
                                ,
                                A.M4OOCD AS AllocNumber  --Degenerate
                                ,
                                CASE WHEN ( LEN(A.M4B320) <> 7
                                            OR A.M4B320 IS NULL
                                          ) THEN '1900M01D01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), A.M4B320),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), A.M4B320),
                                                      4, 2) + 'D'
                                          + RIGHT(CONVERT(VARCHAR(9), A.M4B320),
                                                  2)
                                END --AS AllocDate
                                ,
                                CASE WHEN ( LEN(B.BUSQTX) <> 5
                                            OR B.BUSQTX IS NULL
                                          ) THEN '1900M01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUSQTX),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUSQTX),
                                                      4, 2)
                                END --AS AccountingPeriod
                                ,
                                '-9999' -- AS EntryUser_CD 
				--, EDW_Staging.dbo.ISNullOrBlank(LTRIM(RTRIM(B.BUENUS)),'-9999')-- AS EntryUser_CD 
                                ,
                                CASE WHEN ( LEN(B.BUADDT) <> 7
                                            OR B.BUADDT IS NULL
                                          ) THEN '1900M01D01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUADDT),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUADDT),
                                                      4, 2) + 'D'
                                          + RIGHT(CONVERT(VARCHAR(9), B.BUADDT),
                                                  2)
                                END --AS EntryDate 
                                , 
				---------------
                                CASE WHEN ( LEN(B.BUADDT) <> 7
                                            OR B.BUADDT IS NULL
                                          ) THEN '01/01/1900 00:00:00'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 2)
                                          + ' '
                                          + LEFT(CASE WHEN BUETIM IS NULL
                                                      THEN '00:00:01'
                                                      ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                           + CONVERT(VARCHAR(6), BUETIM)
                                                 END, 2) + ':'
                                          + RIGHT(LEFT(CASE WHEN BUETIM IS NULL
                                                            THEN '00:00:01'
                                                            ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                              + CONVERT(VARCHAR(6), BUETIM)
                                                       END, 4), 2) + ':'
                                          + RIGHT(CASE WHEN BUETIM IS NULL
                                                       THEN '00:00:01'
                                                       ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                            + CONVERT(VARCHAR(6), BUETIM)
                                                  END, 2)
                                END 
						------------------
                                ,
                                B.BUETIM --AS EntryTime 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUUEST,
                                                              '-9999') --AS AllocMethod_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTPST,
                                                              '-9999') --AS AllocSessSts_CD
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTQST,
                                                              '-9999') --AS AllocReversible  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUNRGU,
                                                              '-9999') --AS NarrativeGrp_CD  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTRST,
                                                              '-9999') --AS AllocSource_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BURVAC,
                                                              '-9999') --AS ReverseAllocNum, --Degenerate 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTSST,
                                                              '-9999') --AS AllocBalLevel_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SPA1,
                                                              '-9999') --AS PaidAmt_CD 
                                ,
                                C.E5TAQV AS AuditNum  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(C.E5GRII,
                                                              '-9999') --AS GrossRI_CD, 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(C.E5M1CD,
                                                              '-9999') --AS OrigCurr_CD, 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4OSCD,
                                                              '-9999') --AS SettCurr_CD, 
                                ,
                                A.M4E5X1 AS AcctToBaseRate  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SHST,
                                                              'Uncoded') --AS AcctToBaseOper  --Degenerate
                                ,
                                A.M4E5X2 AS OrigToBaseRate--  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SIST,
                                                              'Uncoded') --AS OrigToBaseOper  --Degenerate
                                ,
                                A.M4AVVA AS SettToBaseRate  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SJST,
                                                              'Uncoded') --AS SettToBaseOper  --Degenerate
                                ,
                                A.M4B310 --AS OpenAmtUSD 
                                ,
                                A.M4B308 --AS OpenAmtOrig 
                                ,
                                A.M4B311 --AS OpenAmtSett 
                                ,
                                A.M4B314 --AS AllocAmtUSD 
                                ,
                                A.M4B312 --AS AllocAmtOrig 
                                ,
                                A.M4AJVA --AS AllocAmtSett 
                                ,
                                A.M4E5AB --AS SettXDiffAmtUSD
                        FROM    src_genius_db.dbo.ZSM4DF00_StatisticsPostingAmount A
                                LEFT OUTER JOIN src_genius_db.dbo.ZSE5DF00_StatisticsPosting C ON A.M4MINB = C.E5MINB
                                LEFT OUTER JOIN src_genius_db.dbo.ZSBUDF00_AllocationSession B ON A.M4OOCD = B.BUOOCD
                                --INNER JOIN src_genius_db.dbo.ZWE9DF00 ZWE9 ON C.E5TAQV = ZWE9.E9EDFK
                        WHERE   
							( 
							/*Entry date*/		
								LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 2)
								 >= DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
								 
							OR
							/* Allocated date*/	
							CASE 
								WHEN C.E5E5D2<>0  THEN LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 2)
								ELSE '1900-01-01'
							END
								 >= DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
								 
							)
											/*( ZWE9.E9EDFN = 'ACCOUNTS' )
                                AND ( CONVERT(DATETIME, SUBSTRING(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                                              4, 2) + '/'
                                      + RIGHT(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                              2) + '/20'
                                      + SUBSTRING(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                                  2, 2)) >= ( SELECT
                                                              CONVERT(DATETIME, etlData)
                                                              FROM
                                                              EDW_STAGING.dbo._ETLControl
                                                              WHERE
                                                              etlKey = 'CDC_Date'
                                                            ) )
							*/

	UPDATE EDW_Staging.genius.TDS_Account_Allocation
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(                                                             
															 StatsLedgerSeq,
															 StatsPostingAmtSeq
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              StatsLedgerSeq,
                                              '_',
                                              StatsPostingAmtSeq
                                          )
	WHERE 1=1;

	EXEC EDW_PREPROD.cognos.usp_load_audit_numbers_acct_allocation_gns 2;

	
------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].[Genius].TDS_Account_Allocation
	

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
	

