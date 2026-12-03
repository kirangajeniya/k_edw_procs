-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_policy_additional_section_fields_edw



CREATE PROCEDURE dbo.usp_load_att_policy_additional_section_fields_edw
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 

				TRUNCATE TABLE [dbo].[ATT_POLICY_ADDITIONAL_SECTION_FIELDS_EDW]
			
				--INSERT INTO [dbo].[ATT_POLICY_ADDITIONAL_SECTION_FIELDS_EDW]
				--	 SELECT * FROM [dbo].[ATT_POLICY_ADDITIONAL_SECTION_FIELDS_EDW] WHERE END_DATE = '12-31-9999'

				INSERT INTO [dbo].[ATT_POLICY_ADDITIONAL_SECTION_FIELDS_EDW]
					    ([BE_ID]
					   ,[POLICY_CODE] 
					   ,[SECTION_CODE] 
					   ,[TRANSACTION_ID] 
					   ,[HOUSE_TYPE] 
					   ,[STATE_CODE]  
					   ,[DWELLING] 
					   ,[OTHER_PERMANENT_STRUC]
					   ,[CONTENTS]
					   ,[LOSS_OF_USE]  
					   ,[PERSONAL_LIABILITY] 
					   ,[MEDICAL] 
					   ,[SUMP_PUMP_SEWERS_DRAINS]  
					   ,[RESIDENCE_TYPE] 
					   ,[TIV] 
					   ,[HURRICANE/WINDDEDUCTIBLE]  
					   ,[AOP_DEDUCTIBLE] 
					   ,[HOME_SYSTEMS_LIMIT]  
					   ,[CYBER_LIMIT]  
					   ,[LIAB_EXTENSION] 
					   ,[HSP_INCL] 
					   ,[COVERAGE_CODE] 
					   ,[TERRITORY_CODE]  
					   ,[SUBLINE_CODE]
					   ,[SERVICE_LINE] 
					   ,[OCCUPANCY] 
					   ,[ROOF_SHAPE] 
					   ,[OPENING_PROTECTION] 
					   ,[WIND_MITIGATION_CREDITS] 
					   ,[UNINSURED_UNDERINSURED_LIABILITY]  
					   ,[EMPLOYMENT_PRACTICES_LIABILITY]  
					   ,[DIRECTORS_AND_OFFICERS_LIABILITY]  
					   ,[LOCATION_COVERAGEID_NEW]
					   ,[UNINSURED_UNDERINSURED_MOTORIST_LIABILITY] 
					   ,[EXCESS_LIABILITY_COVERAGE]  
					   ,[ARTICLE_TYPE] 
					   ,[BLANKET_COVERAGE]  
					   ,[BLANKET_SINGLE_ARTICLE_LIMIT]  
					   ,[BLANKET_HIGHEST_VALUE_ITEM] 
					   ,[SCHEDULE_COVERAGE] 
					   ,[SCHEDULED_HIGHEST_VALUE_LIMIT]  
					   ,[GENERIC_INSTANCE_NUMBER]
					   ,[CONSTRUCTION_FLAG] 
					   ,[SLA_TRANSACTION]
					   ,[START_DATE] 
					   ,[END_DATE])
				SELECT  'P'+CAST([be_id] AS varchar) AS be_id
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
										   ,[HURRICANE/WINDDEDUCTIBLE]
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
										      ,[START_DATE] 
											,[END_DATE]
				 FROM [cognos].[att_policy_additional_section_fields] a
				 WHERE  end_date = '9999-12-31'


/*Gather info for etl_controller*/

			SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_policy_additional_section_fields (NOLOCK)

			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
       END TRY

	   BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	

