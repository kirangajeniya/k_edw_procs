-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMWLL


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMWLL
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMWLL
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMWLL.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		07/25/2016   Edwin I.	2 new columns added to source and lookup tables

*************************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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

-- LOOKUP_DRAGON_POLICY_IMWLL

				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMWLL] ;
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMWLL]
					   (
           				[PLCY_NBR]
					   ,[SUBID]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[TIMESTAMP]
					   ,[IM7655]
					   ,[IM7667]
					   ,[IM7672]
					   ,[IM7675]
					   ,[IM7655_CAT_LIMIT]
					   ,[IM7655_ADDL_DEBRIS]
					   ,[IM7655_EMER_DAYS]
					   ,[IM7655_FRAUD_DECEIT]
					   ,[IM7655_EARNED_WAREHOUSE]
					   ,[IM7655_NEWLY_ACQUIRED]
					   ,[IM7655_POLLUTANT_CLEANUP]
					   ,[IM7655_REWARDS]
					   ,[IM7655_DED]
					   ,[IM7655_COMMENT]
					   ,[IM7667_REPORTING_PERIOD]
					   ,[IM7667_ADJUSTMENT_PERIOD]
					   ,[IM7667_DEPOSIT_PREMIUM]
					   ,[IM7667_MINIMUM_PREMIUM]
					   ,[IM7672_CAT_LIMIT]
					   ,[IM7672_SPOIL_DED]
					   ,[IM7672_REFRIG]
					   ,[IM7672_BREAKDOWN]
					   ,[IM7672_RCEB]
					   ,[IM7672_PDEB]
					   ,[IM7672_RCOC]
					   ,[IM7672_PDOC]
					   ,[IM7675_LIMIT_ALL_LOCATIONS]
					   ,[IM7675_TRANSIT_LIMIT]
					   ,[IM7675_PROCESS_WORK_DED]
					   ,[IM7675_PROP_DESC]
					   ,[AOP_PREMIUM]
					   ,[TERRORISM_PREMIUM]
					   ,[FLOOD_PREMIUM]
					   ,[WIND_PREMIUM]
					   ,[EARTHQUAKE_PREMIUM]
					   ,[EB_PREMIUM]
					   ,[RF_FIRE_LOI]
					   ,[RF_FIRE_MONTH_RECEIPTS]
					   ,[RF_FIRE_LIMITATION]
					   ,[RF_FIRE_GROUP1_LOSS]
					   ,[RF_FIRE_GROUP2_LOSS]
					   ,[RF_FIRE_AFLL]
					   ,[RF_FIRE_SPECIAL_PERILS]
					   ,[RF_FIRE_LOSS_COST]
					   ,[RF_FIRE_DEDUCTIBLE]
					   ,[RF_FIRE_IRPM]
					   ,[RF_HP_RECEIPTS]
					   ,[RF_HP_LOAD]
					   ,[RF_SPRINKLER_FACTOR]
					   ,[RF_HP_DEDUCTIBLE]
					   ,[RF_HP_IRPM]
					   ,[RF_CS_GROSS_RECEIPTS]
					   ,[RF_CS_RECEIPTS]
					   ,CONSTRUCTION_TYPE
					   ,PROTECTION_CLASS 
				)
				SELECT 
					  att_plcy.PLCY_NBR as PLCY_NBR
					  , st.[SUBID]
					  , st.[DRAGON_OBJECT_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TRANSACTION_ID]
					  , st.[TIMESTAMP]
					  , st.[IM7655]
					  , st.[IM7667]
					  , st.[IM7672]
					  , st.[IM7675]
					  , st.[IM7655_CAT_LIMIT]
					  , st.[IM7655_ADDL_DEBRIS]
					  , st.[IM7655_EMER_DAYS]
					  , st.[IM7655_FRAUD_DECEIT]
					  , st.[IM7655_EARNED_WAREHOUSE]
					  , st.[IM7655_NEWLY_ACQUIRED]
					  , st.[IM7655_POLLUTANT_CLEANUP]
					  , st.[IM7655_REWARDS]
					  , st.[IM7655_DED]
					  , st.[IM7655_COMMENT]
					  , st.[IM7667_REPORTING_PERIOD]
					  , st.[IM7667_ADJUSTMENT_PERIOD]
					  , st.[IM7667_DEPOSIT_PREMIUM]
					  , st.[IM7667_MINIMUM_PREMIUM]
					  , st.[IM7672_CAT_LIMIT]
					  , st.[IM7672_SPOIL_DED]
					  , st.[IM7672_REFRIG]
					  , st.[IM7672_BREAKDOWN]
					  , st.[IM7672_RCEB]
					  , st.[IM7672_PDEB]
					  , st.[IM7672_RCOC]
					  , st.[IM7672_PDOC]
					  , st.[IM7675_LIMIT_ALL_LOCATIONS]
					  , st.[IM7675_TRANSIT_LIMIT]
					  , st.[IM7675_PROCESS_WORK_DED]
					  , st.[IM7675_PROP_DESC]
					  , st.[AOP_PREMIUM]
					  , st.[TERRORISM_PREMIUM]
					  , st.[FLOOD_PREMIUM]
					  , st.[WIND_PREMIUM]
					  , st.[EARTHQUAKE_PREMIUM]
					  , st.[EB_PREMIUM]
					  , st.[RF_FIRE_LOI]
					  , st.[RF_FIRE_MONTH_RECEIPTS]
					  , st.[RF_FIRE_LIMITATION]
					  , st.[RF_FIRE_GROUP1_LOSS]
					  , st.[RF_FIRE_GROUP2_LOSS]
					  , st.[RF_FIRE_AFLL]
					  , st.[RF_FIRE_SPECIAL_PERILS]
					  , st.[RF_FIRE_LOSS_COST]
					  , st.[RF_FIRE_DEDUCTIBLE]
					  , st.[RF_FIRE_IRPM]
					  , st.[RF_HP_RECEIPTS]
					  , st.[RF_HP_LOAD]
					  , st.[RF_SPRINKLER_FACTOR]
					  , st.[RF_HP_DEDUCTIBLE]
					  , st.[RF_HP_IRPM]
					  , st.[RF_CS_GROSS_RECEIPTS]
					  , st.[RF_CS_RECEIPTS]

					  , st.CONSTRUCTION_TYPE
					  , st.PROTECTION_CLASS 

				  FROM [AW_SRC].[darwin].[DW_POLICY_IMWLL] as st
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
							AND att_plcy.END_DATE = '12/31/9999'
					WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_IMWLL] y
									WHERE st.SUBID = y.SUBID
							)
							AND att_plcy.PLCY_NBR IS NOT NULL; 
						
						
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

