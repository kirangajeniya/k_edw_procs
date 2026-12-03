-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PRODUCT_DEPT_LOB


-- SELECT COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT_LOB
-- EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PRODUCT_DEPT_LOB

CREATE PROCEDURE dbo.usp_load_LOOKUP_PRODUCT_DEPT_LOB
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PRODUCT_DEPT_LOB
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT_LOB.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**		2025-09-25	Vl.Savchuk			Truncate/Insert replaced by Merge with modified policies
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

		DECLARE @DT DATETIME;
        SELECT @DT = ISNULL(MAX(modify_datetime), '1900-01-01') FROM edw_preprod.dbo.LOOKUP_PRODUCT_DEPT_LOB

		MERGE edw_preprod.dbo.LOOKUP_PRODUCT_DEPT_LOB AS TARGET
		USING
		(
                SELECT
                        PLCY_PROD_DEPT AS PRODDEPT_BE ,
                        PLCY_PROD_GRP_CD AS [Product Group Code] ,
                        PLCY_PROD_GRP_NAME AS [Product Group Name] ,
                        PLCY_PROD_DEPT_NAME AS [Product Department Name] ,
                        PLCY_PROD_DEPT_CD AS [Product Department Code] ,
                        PLCY_LOB AS LOB_BE ,
                        PLCY_LOB_NAME AS LOB ,
                        PLCY_LOB_CD AS [LOB Code],
						MAX(modify_datetime) AS modify_datetime
                FROM    edw_preprod.dbo.vw_MapPolicy
                WHERE   modify_datetime > @DT
                        AND PLCY_PROD_DEPT_NAME <> 'Not classified at this level'
                        AND PLCY_LOB_NAME <> 'Not classified at this level'
				        AND PLCY_PROD_DEPT_CD NOT IN ( 'AUTO', 'E&O', 'FAC', 'FIN',
                                               'HO', 'MISC', 'MULT', 'OTHR',
                                               'PROD', 'PROF', 'RCS', 'RICA',
                                               'ROI', 'RPS', 'RPT', 'WC' )
				GROUP BY
                        PLCY_PROD_DEPT,
                        PLCY_PROD_GRP_CD,
                        PLCY_PROD_GRP_NAME,
                        PLCY_PROD_DEPT_NAME,
                        PLCY_PROD_DEPT_CD,
                        PLCY_LOB,
                        PLCY_LOB_NAME,
                        PLCY_LOB_CD						
		) AS SOURCE ON 
			TARGET.PRODDEPT_BE = SOURCE.PRODDEPT_BE AND 
			TARGET.[Product Group Code] = SOURCE.[Product Group Code] AND 
			TARGET.[Product Department Code] = SOURCE.[Product Department Code] AND 
			TARGET.LOB_BE = SOURCE.LOB_BE
		WHEN MATCHED AND SOURCE.modify_datetime <> TARGET.modify_datetime
			THEN
				UPDATE
					SET 
						TARGET.[Product Group Code] = SOURCE.[Product Group Code],
						TARGET.[Product Group Name] = SOURCE.[Product Group Name],
						TARGET.[Product Department Name] = SOURCE.[Product Department Name],
						TARGET.[Product Department Code] = SOURCE.[Product Department Code],
						TARGET.LOB = SOURCE.LOB,
						TARGET.[LOB Code] = SOURCE.[LOB Code],
						TARGET.modify_datetime = SOURCE.modify_datetime
		WHEN NOT MATCHED
			THEN
				INSERT
				(
					PRODDEPT_BE ,
					[Product Group Code] ,
					[Product Group Name] ,
					[Product Department Name] ,
					[Product Department Code] ,
					LOB_BE ,
					LOB ,
					[LOB Code],
					modify_datetime
				)
				VALUES
				(
					SOURCE.PRODDEPT_BE ,
					SOURCE.[Product Group Code] ,
					SOURCE.[Product Group Name] ,
					SOURCE.[Product Department Name] ,
					SOURCE.[Product Department Code] ,
					SOURCE.LOB_BE ,
					SOURCE.LOB ,
					SOURCE.[LOB Code],
					SOURCE.modify_datetime
				)
		;

        SET @vn_rows_processed = ROWCOUNT_BIG()

		DECLARE @DW SMALLINT = datepart(dw,getdate())
		IF @DW = 1 -- Weekly data cleanup on SUNDAY
		BEGIN
			DELETE LKP
			FROM edw_preprod.dbo.LOOKUP_PRODUCT_DEPT_LOB LKP
				LEFT JOIN
				(
					SELECT DISTINCT
							PLCY_PROD_DEPT,
							PLCY_PROD_GRP_CD,
							PLCY_PROD_DEPT_CD,
							PLCY_LOB
					FROM    edw_preprod.dbo.vw_MapPolicy
					WHERE   PLCY_PROD_DEPT_NAME <> 'Not classified at this level'
							AND PLCY_LOB_NAME <> 'Not classified at this level'
							AND PLCY_PROD_DEPT_CD NOT IN ( 'AUTO', 'E&O', 'FAC', 'FIN',
													'HO', 'MISC', 'MULT', 'OTHR',
													'PROD', 'PROF', 'RCS', 'RICA',
													'ROI', 'RPS', 'RPT', 'WC' )
				) MAP ON 
					LKP.PRODDEPT_BE = MAP.PLCY_PROD_DEPT AND 
					LKP.[Product Group Code] = MAP.PLCY_PROD_GRP_CD AND 
					LKP.[Product Department Code] = MAP.PLCY_PROD_DEPT_CD AND 
					LKP.LOB_BE = MAP.PLCY_LOB

			WHERE MAP.PLCY_PROD_DEPT IS NULL AND MAP.PLCY_PROD_GRP_CD IS NULL AND MAP.PLCY_PROD_DEPT_CD IS NULL AND MAP.PLCY_LOB IS NULL

	        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		END
						
		/*Gather info for etl_controller*/
			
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

