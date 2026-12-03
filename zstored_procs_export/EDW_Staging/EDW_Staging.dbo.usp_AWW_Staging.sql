-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_AWW_Staging


CREATE PROCEDURE [dbo].[usp_AWW_Staging]
AS /*****************************************************************************
	**		Name:	[dbo].[USP_AWW_STAGING_TABLE]
	**		Desc:	updating  table 
	**		Tables:  dbo.STG_CBE_AWW
	**	 			
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		06/05/2013	Dipen Shah			dbo.STG_CBE_AWW is a staging table for AWW
	**		12/22/2014	Tom Quinn			switched code to use Sharepoint data

											Initial Version
	**		12/30/2013	Tom Pickrell		delete aww info for policy C018910/001, policy was cancelled
	**
	**		11-Aug-2015	Tom Quinn			Change to use AWW portal and standalone
	**		22-Jun-2016	Tom Quinn			Added policy exclusion TC18501/003
	**		4-Jul-2016	Tom Quinn			Added fix for NEW YORK branch
	**      2025-03-28  Seva Posviatenko	RPT-39 Adding two columns [PremiumCollection], [PlacementType] 
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

    IF NOT EXISTS ( SELECT  1
                    FROM    dbo.sysobjects
                    WHERE   id = OBJECT_ID(N'[dbo].[usp_AWW_Staging]')
                            AND OBJECTPROPERTY(id, N'IsProcedure') = 1 )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN

            BEGIN TRY 

                BEGIN TRANSACTION 

                TRUNCATE TABLE [EDW_Staging].[dbo].[STG_CBE_AWW]

                INSERT  INTO [EDW_Staging].[dbo].[STG_CBE_AWW]
                        ( [PolicyNumber] ,
                          [TypeAWW] ,
                          [MasterPolicyNumber] ,
                          [MasterBranchCode] ,
                          [MasterDepartmentcode] ,
                          [MasterBusinessTypeCode] ,
                          [AffiliateTiedLimit] ,
                          [Tied_IN_LIMITS_INSTRUCTIONS] ,
                          [SOURCE],
						  [PremiumCollection],
						  [PlacementType]
 
                        )
/*
DesignationType	DesignationDescription
1	Master
2	Affiliated
3	Standalone
*/
-- Master Policies
                        SELECT  CASE WHEN SourceSystem = 'Dragon'
                                     THEN PolicyId + '/' + UniqueId
                                     ELSE PolicyId
                                END PolicyNumber ,
                                'M' TypeAWW ,
                                '' MasterPolicyNumber ,
                                '' MasterBranchCode ,
                                '' MasterDepartmentcode ,
                                '' MasterBusinessTypeCode ,
                                '' AffiliateTiedLimit ,
                                '' Tied_IN_LIMITS_INSTRUCTIONS ,
                                UPPER(SourceSystem) SOURCE ,
								ISNULL(pd.PremiumCollection, '') PremiumCollection ,
								ISNULL(pd.PlacementType, '') PlacementType
                        FROM    EDW_PREPROD.dbo.[PolicyDesignations] pd
                        WHERE   designationtype = 1 -- Master policies
                        UNION ALL

  -- Affiliate policies
                        SELECT  CASE WHEN pd.SourceSystem = 'Dragon'
                                     THEN pd.PolicyId + '/' + pd.UniqueId
                                     ELSE pd.PolicyId
                                END PolicyNumber ,
                                'A' TypeAWW ,
                                CASE WHEN pdm.SourceSystem = 'Dragon'
                                     THEN pdm.PolicyId + '/' + pdm.UniqueId
                                     ELSE pdm.PolicyId
                                END MasterPolicyNumber ,
                                pdm.BranchCode MasterBranchCode ,
                                pdm.DepartmentCode MasterDepartmentcode ,
                                pdm.BusinessTypeCode MasterBusinessTypeCode ,
                                CASE WHEN pd.TiedInLimits = '1' THEN 'Y'
                                     ELSE 'N'
                                END AffiliateTiedLimit ,
                                ISNULL(pd.ClaimsExaminerInstructions, '') Tied_IN_LIMITS_INSTRUCTIONS ,
                                UPPER(pd.SourceSystem) SOURCE ,
								ISNULL(pd.PremiumCollection, '') PremiumCollection ,
								ISNULL(pd.PlacementType, '') PlacementType
                        FROM    EDW_PREPROD.dbo.[PolicyDesignations] pd
                                INNER JOIN EDW_PREPROD.dbo.[PolicyDesignations] pdm ON pdm.StableId = pd.MasterPolicyStableId
                        WHERE   pd.designationtype = 2 -- Affiliate policies
                        UNION ALL
  
  -- Standalone policies
                        SELECT  CASE WHEN SourceSystem = 'Dragon'
                                     THEN PolicyId + '/' + UniqueId
                                     ELSE PolicyId
                                END PolicyNumber ,
                                'S' TypeAWW ,
                                CASE WHEN SourceSystem = 'Dragon'
                                     THEN PolicyId + '/' + UniqueId
                                     ELSE PolicyId
                                END MasterPolicyNumber ,
                                pd.BranchCode MasterBranchCode ,
                                pd.DepartmentCode MasterDepartmentcode ,
                                pd.BusinessTypeCode MasterBusinessTypeCode ,
                                CASE WHEN pd.TiedInLimits = '1' THEN 'Y'
                                     ELSE 'N'
                                END AffiliateTiedLimit ,
                                ISNULL(pd.ClaimsExaminerInstructions, '') Tied_IN_LIMITS_INSTRUCTIONS ,
                                UPPER(pd.SourceSystem) SOURCE ,
								ISNULL(pd.PremiumCollection, '') PremiumCollection ,
								ISNULL(pd.PlacementType, '') PlacementType
                        FROM    EDW_PREPROD.dbo.[PolicyDesignations] pd
                        WHERE   pd.designationtype = 3 -- Standalone policies

 
                DELETE  FROM [EDW_Staging].[dbo].[STG_CBE_AWW]
                WHERE   policynumber IN ( 'C018910/001' , 'TC18501/003' )

				UPDATE EDW_Staging.dbo.stg_cbe_aww
				SET masterbranchcode = 'NEWYORK'
				WHERE masterbranchcode = 'NEW YORK'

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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH	


        END

