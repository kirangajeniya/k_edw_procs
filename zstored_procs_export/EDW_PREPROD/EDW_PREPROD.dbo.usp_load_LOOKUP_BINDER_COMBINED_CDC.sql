-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_BINDER_COMBINED_CDC


--SELECT * FROM EDW_PREPROD.dbo.LOOKUP_BINDER_COMBINED_CDC;

CREATE   PROCEDURE [dbo].[usp_load_LOOKUP_BINDER_COMBINED_CDC]
AS

	/**********************************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_BINDER_COMBINED_CDC
	**		Desc:	This proc truncates and loads EDW_PREPROD.dbo.LOOKUP_BINDER_COMBINED_CDC.
	**
	**		Date:	        Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		25/11/2025	Colin Daley		    CDC for binder / master policies for FDR.
	**		28/11/2025	Vitalii Gr.			Add snapshot table to track all types of hierarchy changes
    **
	**********************************************************************************************************************/

	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION
         
		IF OBJECT_ID('tempdb..#binder_all_sources') IS NOT NULL DROP TABLE #binder_all_sources

		SELECT 
			policysource AS PolicySource
			, policynumber AS PolicyNumber
			, calculatedmasterpolicy AS MasterPolicy		
		INTO #binder_all_sources
		FROM (
			SELECT  MAX( CASE WHEN replace(TRIM(MasterPolicy), char(9), '') = '' THEN replace(TRIM(PolicyNumber), char(9), '') ELSE replace(TRIM(MasterPolicy), char(9), '') END) AS calculatedmasterpolicy,                             
					replace(TRIM(PolicyNumber), char(9), '') AS policynumber,
					'Genius' AS policysource
			FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS
			GROUP BY policynumber
                  
			UNION ALL
                  
			SELECT  CASE WHEN replace(TRIM(MasterPolicy), char(9), '') = '' THEN replace(TRIM(PolicyNumber), char(9), '') ELSE replace(TRIM(MasterPolicy), char(9), '') END AS calculatedmasterpolicy, 
					replace(TRIM(PolicyNumber), char(9), '') AS policynumber,
					'Openbox' AS policysource
			FROM   EDW_PREPROD.dbo.LOOKUP_BINDER_OB 
                  
			UNION ALL
                  
			SELECT  CASE WHEN replace(TRIM(MasterPolicy), char(9), '') = 'N/A' THEN replace(TRIM(PolicyNumber), char(9), '') ELSE replace(TRIM(MasterPolicy), char(9), '') END AS calculatedmasterpolicy, 
					replace(TRIM(PolicyNumber), char(9), '') AS policynumber,
					'Websure' AS policysource
			FROM    EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE WebsureBinder
		) d


		-----------------------------
		INSERT INTO dbo.LOOKUP_BINDER_COMBINED_CDC_LOG (PolicySource, PolicyNumber, OldMasterPolicy, NewMasterPolicy, ChangeType)
        SELECT
			Curr.PolicySource,
            Curr.PolicyNumber,
            Prev.MasterPolicy,
            Curr.MasterPolicy,
            CASE 
                -- Case 1: Child becomes Master (Promotion)
                WHEN (Prev.MasterPolicy <> Prev.PolicyNumber) AND (Curr.MasterPolicy = Curr.PolicyNumber) THEN 'Promotion'
                -- Case 2: Master becomes Child (Demotion)
                WHEN (Prev.MasterPolicy = Prev.PolicyNumber) AND (Curr.MasterPolicy <> Curr.PolicyNumber) THEN 'Demotion'
                -- Case 3: Child changes Master (Re-parenting)
                WHEN (Prev.MasterPolicy <> Prev.PolicyNumber) AND (Curr.MasterPolicy <> Curr.PolicyNumber) AND (Prev.MasterPolicy <> Curr.MasterPolicy) THEN 'Re-parenting'                
                ELSE 'Unclassified Change'
            END AS ChangeType            
        FROM #binder_all_sources Curr
        INNER JOIN dbo.LOOKUP_BINDER_COMBINED_CDC Prev ON Curr.PolicySource = Prev.PolicySource AND Curr.PolicyNumber = Prev.PolicyNumber AND IsCurrentFlag = 1
        WHERE Curr.MasterPolicy <> Prev.MasterPolicy;

		
		-----------------------------
		INSERT  INTO dbo.LOOKUP_BINDER_COMBINED_CDC
		SELECT   	PolicyNumber,
					MasterPolicy,
					PolicySource,
					StartDate,
					EndDate,
					IsCurrentFlag
		FROM    ( MERGE dbo.LOOKUP_BINDER_COMBINED_CDC lbcf
					USING #binder_all_sources bas
					ON ( lbcf.PolicyNumber = bas.PolicyNumber AND bas.policysource = lbcf.policysource)
					WHEN NOT MATCHED 
						THEN
						INSERT VALUES
						( bas.PolicyNumber ,
							bas.MasterPolicy ,
							bas.policysource,
							GETDATE(),
							'9999-12-31' ,
							1
						)
							WHEN MATCHED AND lbcf.IsCurrentFlag = 1
								AND ( lbcf.MasterPolicy <> bas.MasterPolicy )
								THEN
							UPDATE          SET
							lbcf.IsCurrentFlag = 0 ,
							lbcf.EndDate = GETDATE()
								OUTPUT
									$Action Action_Out ,
									bas.PolicyNumber,
									bas.MasterPolicy,
									bas.policysource,
									GETDATE() AS StartDate,
									'9999-12-31' AS EndDate,
									1 IsCurrentFlag) AS MERGE_OUT
		WHERE   MERGE_OUT.Action_Out = 'UPDATE';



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
