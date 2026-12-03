-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_ClaimCatastropheCode



CREATE PROCEDURE [Websure].[usp_load_ClaimCatastropheCode]
AS

/************************************************************************************************************************************

**		Name:	[EDW_Staging].[Websure].[usp_load_ClaimCatastropheCode]
**
**		Date:	    Author:				Description:
**		----------	-----------------	---------------------------------------
**		09Nov2023	Sonal Pathak		SD-248901 - Manually adding '022D' CAT Code since it is not within Genius
***************************************************************************************************************************************/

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

		TRUNCATE TABLE Websure.ClaimCatastropheCode;

		INSERT INTO Websure.ClaimCatastropheCode
        ( [CAT_CD] ,
          [CAT_NAME] ,
          [CAT_QUAL] ,
		  [CAT_LEVEL]
        )
		 --SELECT '0000', 'Test Catastrophe', 'I'
		SELECT cat_cd, cat_name, 'I' as cat_qual, cat_level FROM
			(
			SELECT cat_cd, cat_name, Level as Cat_Level
			 , ROW_NUMBER() OVER(PARTITION BY CAT_CD ORDER BY ord ) AS RowOrder
			FROM
			(
			SELECT 2 AS LEVEL,  lvl2_cat_cd as CAT_CD, BE_NAME AS CAT_NAME,
			 ROW_NUMBER() OVER(PARTITION BY LVL2_CAT_CD ORDER BY BE_ID) AS RowNo
			, 1 AS ORD
			FROM EDW_PREPROD.cognos.[att_LVL2_CAT] 
			WHERE END_DATE ='9999-12-31 00:00:00.000'
			union all

			SELECT 3 AS LEVEL,  lvl3_cat_cd as CAT_CD, BE_NAME AS CAT_NAME,
			 ROW_NUMBER() OVER(PARTITION BY LVL3_CAT_CD ORDER BY BE_ID desc) AS RowNo
			, 2 AS ORD
			 FROM EDW_PREPROD.cognos.[att_LVL3_CAT] 
			UNION ALL
			SELECT 1 AS LEVEL,  lvl1_cat_cd as CAT_CD, BE_NAME AS CAT_NAME,
			 ROW_NUMBER() OVER(PARTITION BY LVL1_CAT_CD ORDER BY BE_ID desc) AS RowNo
			, 3 AS ORD
			 FROM EDW_PREPROD.cognos.[att_LVL1_CAT] 
			WHERE END_DATE ='9999-12-31 00:00:00.000'
			 -- Include non-Genius sourced Cat Codes, specific to WebSure
			 UNION ALL
			SELECT '1' AS LEVEL, '022D' AS CAT_CD, 'Housing Association' AS CAT_NAME, 1 AS RowNo, 4 AS ORD
			) cat
			WHERE RowNo = 1

		) TT
		WHERE RowOrder = 1
		and cat_cd IN (SELECT DISTINCT CatastropheCode FROM [AW_STG].[websure].[tblClaim])
				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		
		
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
