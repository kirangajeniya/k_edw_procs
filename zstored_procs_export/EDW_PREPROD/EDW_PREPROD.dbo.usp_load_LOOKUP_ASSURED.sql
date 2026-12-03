-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_ASSURED


-- SELECT COUNT(*) FROM edw_preprod.dbo.LOOKUP_ASSURED
-- EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ASSURED

CREATE PROCEDURE dbo.usp_load_LOOKUP_ASSURED
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_ASSURED
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_ASSURED.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**		2025-09-29	Vl.Savchuk			Truncate/Insert replaced by Merge with modified policies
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
        SELECT @DT = ISNULL(MAX(modify_datetime), '1900-01-01') FROM edw_preprod.dbo.LOOKUP_ASSURED

		IF( @DT = '1900-01-01' )
		BEGIN
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_ASSURED
		END

		MERGE edw_preprod.dbo.LOOKUP_ASSURED AS TARGET
		USING
		(
			SELECT * FROM
			(
				SELECT 
					*,
					ROW_NUMBER() OVER(PARTITION BY ASSRD_BE ORDER BY modify_datetime DESC, [Assured State] ASC) AS rNum
				FROM
				(
					SELECT
						assrd AS ASSRD_BE ,
						ASSRD_NAME AS [Assured Name] ,
						ASSRD_CD AS [Assured Code] ,
						ASSRD_ST AS [Assured State] ,
						ASSRD_LEGAL_NM AS [Assured Legal Name] ,
						ASSRD_D_AND_B AS [Assured_DB] ,
						ASSRD_CTRY AS [Assured Country] ,
						MAX(modify_datetime) AS modify_datetime
					FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT
					WHERE modify_datetime > @DT
					GROUP BY
						assrd,
						ASSRD_NAME,
						ASSRD_CD,
						ASSRD_ST,
						ASSRD_LEGAL_NM,
						ASSRD_D_AND_B,
						ASSRD_CTRY
				) AL1
			) AL2
			WHERE rNum = 1
		) AS SOURCE ON 
			TARGET.ASSRD_BE = SOURCE.ASSRD_BE
		WHEN MATCHED AND ISNULL(SOURCE.modify_datetime, '1900-01-01') <> ISNULL(TARGET.modify_datetime, '1900-01-01')
			THEN
				UPDATE
					SET 
						TARGET.[Assured Name] = SOURCE.[Assured Name],
						TARGET.[Assured Code] = SOURCE.[Assured Code],
						TARGET.[Assured State] = SOURCE.[Assured State],
						TARGET.[Assured Legal Name] = SOURCE.[Assured Legal Name],
						TARGET.[Assured_DB] = SOURCE.[Assured_DB],
						TARGET.[Assured Country] = SOURCE.[Assured Country],
						TARGET.modify_datetime = ISNULL(SOURCE.modify_datetime, '1900-01-01')
		WHEN NOT MATCHED
			THEN
				INSERT
				(
					ASSRD_BE,
					[Assured Name],
					[Assured Code],
					[Assured State],
					[Assured Legal Name],
					[Assured_DB],
					[Assured Country],
					modify_datetime
				)
				VALUES
				(
					SOURCE.ASSRD_BE,
					SOURCE.[Assured Name],
					SOURCE.[Assured Code],
					SOURCE.[Assured State],
					SOURCE.[Assured Legal Name],
					SOURCE.[Assured_DB],
					SOURCE.[Assured Country],
					ISNULL(SOURCE.modify_datetime, '1900-01-01')
				)
		;

		DECLARE @DW SMALLINT = datepart(dw,getdate())
		IF @DW = 1 -- Weekly data cleanup on SUNDAY
		BEGIN
			DELETE LKP
			FROM edw_preprod.dbo.LOOKUP_ASSURED LKP
				LEFT JOIN
				(
					SELECT DISTINCT
						assrd AS ASSRD_BE
					FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT
				) MAP ON LKP.ASSRD_BE = MAP.ASSRD_BE
			WHERE MAP.ASSRD_BE IS NULL
		END
						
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

