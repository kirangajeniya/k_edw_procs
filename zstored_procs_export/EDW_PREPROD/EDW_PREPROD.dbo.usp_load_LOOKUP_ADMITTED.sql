-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ADMITTED


CREATE PROCEDURE dbo.usp_load_LOOKUP_ADMITTED
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_ADMITTED
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_ADMITTED.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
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

        TRUNCATE TABLE edw_preprod.dbo.LOOKUP_ADMITTED

			-- LOOKUP admitted

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_ADMITTED
                ( PolicyNumber ,
                  ProductCode ,
                  PolicyCode ,
                  CoverageCode ,
                  AdmittedFlag
					
                )
                SELECT  LTRIM(RTRIM(ZUMA.MAPORF)) AS PolicyNumber ,
                        LTRIM(RTRIM(mamapc)) AS ProductCode ,
                        LTRIM(RTRIM(ZUCE.CEMANU)) + LTRIM(RTRIM(ZUCE.CEMASE)) AS PolicyCode ,
                        LTRIM(RTRIM(ZUCE.CECTCO)) AS CoverageCode ,
                        CASE WHEN LTRIM(RTRIM(ZUMZDF00.MZCO04)) = ''
                             THEN 'Uncoded'
                             ELSE LTRIM(RTRIM(ZUMZDF00.MZCO04))
                        END AS AdmittedFlag
                FROM    SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAVDF00_Value
                        RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK ON ZUCE.CEMANU = ZUSK.SKMANU
                                                              AND ZUCE.CEMASE = ZUSK.SKMASE
                                                              AND ZUCE.CERKRS = ZUSK.SKRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUCE.CEMANU = ZUMA.MAMANU
                                                              AND ZUCE.CEMASE = ZUMA.MAMASE ON ZHAVDF00_Value.AVVLCD = ZUCE.CECV1L
                                                              AND ZHAVDF00_Value.AVAVCD = ZUCE.CECV1F
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ZUM0DF00 ON ZUCE.CEMANU = ZUM0DF00.M0MANU
                                                              AND ZUCE.CEMASE = ZUM0DF00.M0MASE
                                                              AND ZUCE.CERKRS = ZUM0DF00.M0RKRS
                                                              AND ZUCE.CESDSQ = ZUM0DF00.M0SDSQ
                                                              AND ZUCE.CECVSQ = ZUM0DF00.M0CVSQ
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHCVDF00
                        RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ZUMZDF00 ON ZHCVDF00.CVV243 = ZUMZDF00.MZCO01 ON ZUM0DF00.M0EDSG = ZUMZDF00.MZEDSG
                                                              AND ZUCE.CEEDNO = ZUMZDF00.MZVENM
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT ON ZHKT.KTCTCO = ZUCE.CECTCO
                        LEFT OUTER JOIN EDW_Staging.dbo.STG_CBE_Narrative ZNNRDF00 ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
                WHERE   ( mamapc = 'casgu'
                          AND cectco = 'data'
                        )
                        OR ( mamapc = 'caspu'
                             AND cectco = 'OCC'
                           )

						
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

