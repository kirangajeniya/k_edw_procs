-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_AccountMaster_SG


CREATE PROCEDURE [FGEN].[usp_load_AccountMaster_SG]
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
		TRUNCATE TABLE EDW_Staging.FGEN.AccountMaster;
		
		INSERT  INTO EDW_Staging.FGEN.AccountMaster
            ( ACCT_MST_CD ,
              ACCT_MST_NAME ,
              ACCT_CD ,
              SUB_ACCT_CD ,
              MJR_AC_TYPE_CD ,
              MNR_AC_TYPE_CD ,
              ACCT_BRANCH_CD
            )
			--Singapore bank codes--
            SELECT  'FSG'+IAXBK_ID AS [ACCT_MST_CD] ,
                    IAXBK_DC AS [ACCT_MST_NAME] ,
                    RTRIM(LTRIM(IAXBK_GL_ACC_NO_MN)) AS [ACCT_CD] ,
                    '-9999' AS [SUB_ACCT_CD] ,
                    'B/S' AS [MJR_AC_TYPE_CD] ,
                    'BNK' AS [MNR_AC_TYPE_CD] ,
                    'SINGPO' AS [ACCT_BRANCH_CD]
            FROM    AW_SRC.FGEN_SG.IAXMBKCD
			WHERE	ISNULL(IAXBK_ID,'') != ''
			
			UNION
            --Singapore GL Account codes--
            SELECT  
                    'FSG' + ( IAMILNK_GL_AC_CD ) AS [ACCT_MST_CD]  ,
                    MAX(h.IAMPCTL_DESC) AS [ACCT_MST_NAME] ,
					IAMILNK_GL_AC_CD AS [ACCT_CD] ,
                    '-9999' AS [SUB_ACCT_CD] ,
                    MAX(dbo.IsNullOrBlank(b.EDW_MajorAccountTypeCode,'-9999')) AS [MJR_AC_TYPE_CD] ,
					MAX(dbo.IsNullOrBlank(b.EDW_MinorAccountTypeCode,'-9999')) AS [MNR_AC_TYPE_CD] ,
                    'SINGPO' AS [ACCT_BRANCH_CD]
            FROM    AW_SRC.FGEN_SG.IAMILNK l
                    LEFT JOIN AW_SRC.FGEN_SG.IAMPCTL h ON h.IAMPCTL_HOA = l.IAMILNK_HOA
					LEFT JOIN DM_DataStandard.fgen.BankCodeMap b 	ON b.FGEN_HOA_Code = h.IAMPCTL_HOA 
																	AND dbo.IsNullOrBlank(l.IAMILNK_CAT_CD,l.IAMILNK_BANK_CD)=b.FGEN_HOA_Category
																	AND l.IAMILNK_GL_AC_CD = b.FGEN_HOA_GLAccountCode
																	AND b.source_key = 9
            WHERE   IAMILNK_HOA != 'SUSP' -- IN ( 'CLMP', 'UAP', 'CLMR', 'UAR', 'IUP','BANK' )
                    --AND IAMILNK_CAT_CD = 'D'
					AND ISNULL(IAMILNK_GL_AC_CD,'') != ''
			GROUP BY
					l.IAMILNK_GL_AC_CD

			UNION ALL
            

			--Hongkong bank codes--
			SELECT  'FHK'+IAXBK_ID AS [ACCT_MST_CD] ,
                    IAXBK_DC AS [ACCT_MST_NAME] ,
                    RTRIM(LTRIM(IAXBK_GL_ACC_NO_MN)) AS [ACCT_CD] ,
                    '-9999' AS [SUB_ACCT_CD] ,
                    'B/S' AS [MJR_AC_TYPE_CD] ,
                    'BNK' AS [MNR_AC_TYPE_CD] ,
                    'HNGKNG' AS [ACCT_BRANCH_CD]
            FROM    AW_SRC.FGEN_HK.IAXMBKCD
			WHERE	ISNULL(IAXBK_ID,'') != ''
			
			UNION
			--Hongkong GL Account codes--
            SELECT  
                    'FHK' + ( IAMILNK_GL_AC_CD ) AS [ACCT_MST_CD]  ,
                    MAX(h.IAMPCTL_DESC) AS [ACCT_MST_NAME] ,
					IAMILNK_GL_AC_CD AS [ACCT_CD] ,
                    '-9999' AS [SUB_ACCT_CD] ,
                    MAX(dbo.IsNullOrBlank(b.EDW_MajorAccountTypeCode,'-9999')) AS [MJR_AC_TYPE_CD] ,
					MAX(dbo.IsNullOrBlank(b.EDW_MinorAccountTypeCode,'-9999')) AS [MNR_AC_TYPE_CD] ,
                    'HNGKNG' AS [ACCT_BRANCH_CD]
            FROM    AW_SRC.FGEN_HK.IAMILNK l
                    LEFT JOIN AW_SRC.FGEN_HK.IAMPCTL h ON h.IAMPCTL_HOA = l.IAMILNK_HOA
					LEFT JOIN DM_DataStandard.fgen.BankCodeMap b 	ON b.FGEN_HOA_Code = h.IAMPCTL_HOA 
																	AND dbo.IsNullOrBlank(l.IAMILNK_CAT_CD,l.IAMILNK_BANK_CD)=b.FGEN_HOA_Category
																	AND l.IAMILNK_GL_AC_CD = b.FGEN_HOA_GLAccountCode
																	AND b.source_key = 10
            WHERE   IAMILNK_HOA != 'SUSP'--IN ( 'CLMP', 'UAP', 'CLMR', 'UAR', 'IUP','BANK' )
                    --AND IAMILNK_CAT_CD = 'D'
					AND ISNULL(IAMILNK_GL_AC_CD,'') != ''
			GROUP BY
					IAMILNK_GL_AC_CD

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
