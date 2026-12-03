-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_policy_additional_section_fields

CREATE PROCEDURE [cognos].[usp_load_policy_additional_section_fields]
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            INSERT INTO cognos.att_policy_additional_section_fields
            (
			      [be_id]
			     ,[PolicyCode]
      ,[SectionCode]
      ,[TransactionId]
      ,[HouseType]
      ,[StateCode]
      ,[Dwelling]
      ,[OtherPermanentstruc]
      ,[Contents]
      ,[LossOfUse]
      ,[PersonalLiability]
      ,[Medical]
      ,[SumpPumpSewersDrains]
      ,[ResidenceType]
      ,[Tiv]
      ,[Hurricane/WindDeductible]
      ,[AopDeductible]
      ,[HomeSystemsLimit]
      ,[CyberLimit]
      ,[LiabExtension]
      ,[HspIncl]
      ,[CoverageCode]
      ,[TerritoryCode]
      ,[SublineCode]
      ,[ServiceLine]
      ,[Occupancy]
      ,[RoofShape]
      ,[OpeningProtection]
      ,[WindMitigationCredits]
      ,[UninsuredUnderinsuredLiability]
      ,[EmploymentPracticesLiability]
      ,[DirectorsAndOfficersLiability]
      ,[LocationCoverageID_New]
      ,[UninsuredUnderinsuredMotoristLiability]
      ,[ExcessLiabilityCoverage]
      ,[ArticleType]
      ,[BlanketCoverage]
      ,[BlanketSingleArticleLimit]
      ,[BlanketHighestValueItem]
      ,[ScheduleCoverage]
      ,[ScheduledHighestValueLimit]
      ,[GenericInstanceNumber]
      ,[ConstructionFlag]
      ,[SLATransaction]
      ,[old_be_id]
      ,[hash_value]			
            )
            SELECT 
				 
			[be_id]
			     ,[PolicyCode]
      ,[SectionCode]
      ,[TransactionId]
      ,[HouseType]
      ,[StateCode]
      ,[Dwelling]
      ,[OtherPermanentstruc]
      ,[Contents]
      ,[LossOfUse]
      ,[PersonalLiability]
      ,[Medical]
      ,[SumpPumpSewersDrains]
      ,[ResidenceType]
      ,[Tiv]
      ,[Hurricane/WindDeductible]
      ,[AopDeductible]
      ,[HomeSystemsLimit]
      ,[CyberLimit]
      ,[LiabExtension]
      ,[HspIncl]
      ,[CoverageCode]
      ,[TerritoryCode]
      ,[SublineCode]
      ,[ServiceLine]
      ,[Occupancy]
      ,[RoofShape]
      ,[OpeningProtection]
      ,[WindMitigationCredits]
      ,[UninsuredUnderinsuredLiability]
      ,[EmploymentPracticesLiability]
      ,[DirectorsAndOfficersLiability]
      ,[LocationCoverageID_New]
      ,[UninsuredUnderinsuredMotoristLiability]
      ,[ExcessLiabilityCoverage]
      ,[ArticleType]
      ,[BlanketCoverage]
      ,[BlanketSingleArticleLimit]
      ,[BlanketHighestValueItem]
      ,[ScheduleCoverage]
      ,[ScheduledHighestValueLimit]
      ,[GenericInstanceNumber]
      ,[ConstructionFlag]
      ,[SLATransaction]
      ,[old_be_id]
      ,[hash_value]							

            FROM(
			
					MERGE EDW_PREPROD.cognos.att_policy_additional_section_fields AS t USING
						(
							SELECT 
											[be_id]
										   ,[PolicyCode]
										   ,[SectionCode]
										   ,[TransactionId]
										   ,[HouseType]
										   ,[StateCode]
										   ,[Dwelling]
										   ,[OtherPermanentstruc]
										   ,[Contents]
										   ,[LossOfUse]
										   ,[PersonalLiability]
										   ,[Medical]
										   ,[SumpPumpSewersDrains]
										   ,[ResidenceType]
										   ,[Tiv]
										   ,[Hurricane/WindDeductible]
										   ,[AopDeductible]
										   ,[HomeSystemsLimit]
										   ,[CyberLimit]
										   ,[LiabExtension]
										   ,[HspIncl]
										   ,[CoverageCode]
										   ,[TerritoryCode]
										   ,[SublineCode]
										   ,[ServiceLine]
										   ,[Occupancy]
										   ,[RoofShape]
										   ,[OpeningProtection]
										   ,[WindMitigationCredits]
										   ,[UninsuredUnderinsuredLiability]
										   ,[EmploymentPracticesLiability]
										   ,[DirectorsAndOfficersLiability]
										   ,[LocationCoverageID_New]
										   ,[UninsuredUnderinsuredMotoristLiability]
										   ,[ExcessLiabilityCoverage]
										   ,[ArticleType]
										   ,[BlanketCoverage]
										   ,[BlanketSingleArticleLimit]
										   ,[BlanketHighestValueItem]
										   ,[ScheduleCoverage]
										   ,[ScheduledHighestValueLimit]
										   ,[GenericInstanceNumber]
										   ,[ConstructionFlag]
										   ,[SLATransaction]
										   ,[old_be_id]
										   ,[hash_value]	

							FROM AW_STG.[cognos].[stage_att_policy_additional_section_fields] WITH (NOLOCK)
						) s
                ON
                (
                    s.[PolicyCode] = t.[PolicyCode] COLLATE DATABASE_DEFAULT and s.[SectionCode]=t.[SectionCode] COLLATE DATABASE_DEFAULT
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
					[be_id]
			       ,[PolicyCode]
				   ,[SectionCode]
				   ,[TransactionId]
				   ,[HouseType]
				   ,[StateCode]
				   ,[Dwelling]
				   ,[OtherPermanentstruc]
				   ,[Contents]
				   ,[LossOfUse]
				   ,[PersonalLiability]
				   ,[Medical]
				   ,[SumpPumpSewersDrains]
				   ,[ResidenceType]
				   ,[Tiv]
				   ,[Hurricane/WindDeductible]
				   ,[AopDeductible]
				   ,[HomeSystemsLimit]
				   ,[CyberLimit]
				   ,[LiabExtension]
				   ,[HspIncl]
				   ,[CoverageCode]
				   ,[TerritoryCode]
				   ,[SublineCode]
				   ,[ServiceLine]
				   ,[Occupancy]
				   ,[RoofShape]
				   ,[OpeningProtection]
				   ,[WindMitigationCredits]
				   ,[UninsuredUnderinsuredLiability]
				   ,[EmploymentPracticesLiability]
				   ,[DirectorsAndOfficersLiability]
				   ,[LocationCoverageID_New]
				   ,[UninsuredUnderinsuredMotoristLiability]
				   ,[ExcessLiabilityCoverage]
				   ,[ArticleType]
				   ,[BlanketCoverage]
				   ,[BlanketSingleArticleLimit]
				   ,[BlanketHighestValueItem]
				   ,[ScheduleCoverage]
				   ,[ScheduledHighestValueLimit]
				   ,[GenericInstanceNumber]
				   ,[ConstructionFlag]
				   ,[SLATransaction]
				   ,[old_be_id]
				   ,[hash_value]	
                    )
                    VALUES
                    ( 
						[be_id]
			           ,[PolicyCode]
					   ,[SectionCode]
					   ,[TransactionId]
					   ,[HouseType]
					   ,[StateCode]
					   ,[Dwelling]
					   ,[OtherPermanentstruc]
					   ,[Contents]
					   ,[LossOfUse]
					   ,[PersonalLiability]
					   ,[Medical]
					   ,[SumpPumpSewersDrains]
					   ,[ResidenceType]
					   ,[Tiv]
					   ,[Hurricane/WindDeductible]
					   ,[AopDeductible]
					   ,[HomeSystemsLimit]
					   ,[CyberLimit]
					   ,[LiabExtension]
					   ,[HspIncl]
					   ,[CoverageCode]
					   ,[TerritoryCode]
					   ,[SublineCode]
					   ,[ServiceLine]
					   ,[Occupancy]
					   ,[RoofShape]
					   ,[OpeningProtection]
					   ,[WindMitigationCredits]
					   ,[UninsuredUnderinsuredLiability]
					   ,[EmploymentPracticesLiability]
					   ,[DirectorsAndOfficersLiability]
					   ,[LocationCoverageID_New]
					   ,[UninsuredUnderinsuredMotoristLiability]
					   ,[ExcessLiabilityCoverage]
					   ,[ArticleType]
					   ,[BlanketCoverage]
					   ,[BlanketSingleArticleLimit]
					   ,[BlanketHighestValueItem]
					   ,[ScheduleCoverage]
					   ,[ScheduledHighestValueLimit]
					   ,[GenericInstanceNumber]
					   ,[ConstructionFlag]
					   ,[SLATransaction]
					   ,[old_be_id]
					   ,[hash_value]	
                    )
                WHEN MATCHED AND t.end_date = '9999-12-31'
                                 AND (s.hash_value <> t.hash_value COLLATE DATABASE_DEFAULT) THEN

                    UPDATE SET t.end_date = GETDATE()
                OUTPUT $Action Action_Out,

					s.[be_id]
			       ,s.[PolicyCode]
				   ,s.[SectionCode]
				   ,s.[TransactionId]
				   ,s.[HouseType]
				   ,s.[StateCode]
				   ,s.[Dwelling]
				   ,s.[OtherPermanentstruc]
				   ,s.[Contents]
				   ,s.[LossOfUse]
				   ,s.[PersonalLiability]
				   ,s.[Medical]
				   ,s.[SumpPumpSewersDrains]
				   ,s.[ResidenceType]
				   ,s.[Tiv]
				   ,s.[Hurricane/WindDeductible]
				   ,s.[AopDeductible]
				   ,s.[HomeSystemsLimit]
				   ,s.[CyberLimit]
				   ,s.[LiabExtension]
				   ,s.[HspIncl]
				   ,s.[CoverageCode]
				   ,s.[TerritoryCode]
				   ,s.[SublineCode]
				   ,s.[ServiceLine]
				   ,s.[Occupancy]
				   ,s.[RoofShape]
				   ,s.[OpeningProtection]
				   ,s.[WindMitigationCredits]
				   ,s.[UninsuredUnderinsuredLiability]
				   ,s.[EmploymentPracticesLiability]
				   ,s.[DirectorsAndOfficersLiability]
				   ,s.[LocationCoverageID_New]
				   ,s.[UninsuredUnderinsuredMotoristLiability]
				   ,s.[ExcessLiabilityCoverage]
				   ,s.[ArticleType]
				   ,s.[BlanketCoverage]
				   ,s.[BlanketSingleArticleLimit]
				   ,s.[BlanketHighestValueItem]
				   ,s.[ScheduleCoverage]
				   ,s.[ScheduledHighestValueLimit]
				   ,s.[GenericInstanceNumber]
				   ,s.[ConstructionFlag]
				   ,s.[SLATransaction]
				   ,s.[old_be_id]
				   ,s.[hash_value]	
							
					) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_policy_additional_section_fields (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_claim_additional_travel_fields between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

