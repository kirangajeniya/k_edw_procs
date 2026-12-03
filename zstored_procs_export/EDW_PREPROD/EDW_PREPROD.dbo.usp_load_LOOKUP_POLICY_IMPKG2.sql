-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMPKG2


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMPKG2
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMPKG2
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMPKG2.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
 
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


-- LOOKUP_DRAGON_POLICY_IMPKG2

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMPKG2];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMPKG2]
           ([PLCY_NBR]
           ,[SUBID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TRANSACTION_ID]
           ,[TIMESTAMP]
           ,[IMBR_AOP_PREM]
           ,[IMBR_DELAY_IN_COMP_PREM]
           ,[IMBR_GREEN_BUILDING_PREM]
           ,[IMBR_TERRORISM_PREM]
           ,[IMBR_WIND_PREM]
           ,[IMBR_FLOOD_PREM]
           ,[IMBR_EARTHQUAKE_PREM]
           ,[IMBR_EB_PREM]
           ,[IMCE_AOP_PREM]
           ,[IMCE_TERRORISM_PREM]
           ,[IMCE_WIND_PREM]
           ,[IMCE_FLOOD_PREM]
           ,[IMCE_EARTHQUAKE_PREM]
           ,[IMCE_EB_PREM]
           ,[IMMTC_AOP_PREM]
           ,[IMMTC_TERRORISM_PREM]
           ,[IMMTC_WIND_PREM]
           ,[IMMTC_FLOOD_PREM]
           ,[IMMTC_EARTHQUAKE_PREM]
           ,[IMMTC_EB_PREM]
           ,[IMWLL_AOP_PREM]
           ,[IMWLL_TERRORISM_PREM]
           ,[IMWLL_WIND_PREM]
           ,[IMWLL_FLOOD_PREM]
           ,[IMWLL_EARTHQUAKE_PREM]
           ,[IMWLL_EB_PREM]
           ,[IMEXH_AOP_PREM]
           ,[IMEXH_TERRORISM_PREM]
           ,[IMEXH_WIND_PREM]
           ,[IMEXH_FLOOD_PREM]
           ,[IMEXH_EARTHQUAKE_PREM]
           ,[IMMBP_AOP_PREM]
           ,[IMMBP_TERRORISM_PREM]
           ,[IMMBP_WIND_PREM]
           ,[IMMBP_FLOOD_PREM]
           ,[IMMBP_EARTHQUAKE_PREM]
           ,[IMMBP_EB_PREM]
           ,[IMMEF_AOP_PREM]
           ,[IMMEF_TERRORISM_PREM]
           ,[IMMEF_WIND_PREM]
           ,[IMMEF_FLOOD_PREM]
           ,[IMMEF_EARTHQUAKE_PREM]
           ,[IMMEF_EB_PREM]
           ,[IMSPF_AOP_PREM]
           ,[IMSPF_TERRORISM_PREM]
           ,[IMSPF_WIND_PREM]
           ,[IMSPF_FLOOD_PREM]
           ,[IMSPF_EARTHQUAKE_PREM]
           ,[IMSPF_EB_PREM]
           ,[IMBR_IM7055]
           ,[IMBR_IM7059]
           ,[IMBR_IM7062]
           ,[IMBR_IM7080]
           ,[IMBR_IM7086]
           ,[IMBR_IM7095]
           ,[IMBR_IM7007]
           ,[IMBR_IM7032]
           ,[IMBR_IM7033]
           ,[IMBR_CO1072]
           ,[IMCE_IM7055]
           ,[IMCE_IM7059]
           ,[IMCE_IM7062]
           ,[IMCE_IM7080]
           ,[IMCE_IM7086]
           ,[IMCE_IM7095]
           ,[IMCE_IM7007]
           ,[IMCE_IM7032]
           ,[IMCE_IM7033]
           ,[IMCE_CO1072]
           ,[IMEXH_IM7509]
           ,[IMEXH_IM7513]
           ,[IMMBP_IM7507]
           ,[IMMEF_IM7514]
           ,[IMMEF_IM7517]
           ,[IMMTC_IM7455]
           ,[IMMTC_IM7456]
           ,[IMMTC_IM7469]
           ,[IMMTC_IM7472]
           ,[IMMTC_IM7486]
           ,[IMWLL_IM7655]
           ,[IMWLL_IM7667]
           ,[IMWLL_IM7672]
           ,[IMWLL_IM7675]
           ,[IMSPF_IM7506]
           ,[IMBR_CLASSIFICATION]
           ,[IMCOP_CLASSIFICATION]
           ,[IMCE_CLASSIFICATION]
           ,[IMEF_CLASSIFICATION]
           ,[IMMEF_CLASSIFICATION]
           ,[IMMTC_CLASSIFICATION]
           ,[IMWLL_CLASSIFICATION]
           ,[IMSPF_CLASSIFICATION]
           ,[IMMBP_CLASSIFICATION]
           ,[IMBR_CONSTRUCTION_TYPE]
           ,[IMCOP_CONSTRUCTION_TYPE]
           ,[IMWLL_CONSTRUCTION_TYPE]
           ,[IMBR_PROTECTION_CLASS]
           ,[IMCOP_PROTECTION_CLASS]
           ,[IMWLL_PROTECTION_CLASS]
           ,[IMPKG_PRODUCT]
           ,[IMPKG_TRIA]
           ,[IMCOP_CO_1051_FLOOD_COVERAGE]
           ,[IMCOP_CO_1051_FLOOD_OCC_LMT]
           ,[IMCOP_CO_1051_EARTHQUAKE_COV]
           ,[IMCOP_CO_1051_EQ_OCC_LMT]
	)
	SELECT 
	  att_plcy.PLCY_NBR as PLCY_NBR
		, st.[SUBID]
		, st.[DRAGON_OBJECT_ID]
		, st.[USER_SESSION_ID]
		, st.[TRANSACTION_ID]
		, st.[TIMESTAMP]
		, st.[IMBR_AOP_PREM]
		, st.[IMBR_DELAY_IN_COMP_PREM]
		, st.[IMBR_GREEN_BUILDING_PREM]
		, st.[IMBR_TERRORISM_PREM]
		, st.[IMBR_WIND_PREM]
		, st.[IMBR_FLOOD_PREM]
		, st.[IMBR_EARTHQUAKE_PREM]
		, st.[IMBR_EB_PREM]
		, st.[IMCE_AOP_PREM]
		, st.[IMCE_TERRORISM_PREM]
		, st.[IMCE_WIND_PREM]
		, st.[IMCE_FLOOD_PREM]
		, st.[IMCE_EARTHQUAKE_PREM]
		, st.[IMCE_EB_PREM]
		, st.[IMMTC_AOP_PREM]
		, st.[IMMTC_TERRORISM_PREM]
		, st.[IMMTC_WIND_PREM]
		, st.[IMMTC_FLOOD_PREM]
		, st.[IMMTC_EARTHQUAKE_PREM]
		, st.[IMMTC_EB_PREM]
		, st.[IMWLL_AOP_PREM]
		, st.[IMWLL_TERRORISM_PREM]
		, st.[IMWLL_WIND_PREM]
		, st.[IMWLL_FLOOD_PREM]
		, st.[IMWLL_EARTHQUAKE_PREM]
		, st.[IMWLL_EB_PREM]
		, st.[IMEXH_AOP_PREM]
		, st.[IMEXH_TERRORISM_PREM]
		, st.[IMEXH_WIND_PREM]
		, st.[IMEXH_FLOOD_PREM]
		, st.[IMEXH_EARTHQUAKE_PREM]
		, st.[IMMBP_AOP_PREM]
		, st.[IMMBP_TERRORISM_PREM]
		, st.[IMMBP_WIND_PREM]
		, st.[IMMBP_FLOOD_PREM]
		, st.[IMMBP_EARTHQUAKE_PREM]
		, st.[IMMBP_EB_PREM]
		, st.[IMMEF_AOP_PREM]
		, st.[IMMEF_TERRORISM_PREM]
		, st.[IMMEF_WIND_PREM]
		, st.[IMMEF_FLOOD_PREM]
		, st.[IMMEF_EARTHQUAKE_PREM]
		, st.[IMMEF_EB_PREM]
		, st.[IMSPF_AOP_PREM]
		, st.[IMSPF_TERRORISM_PREM]
		, st.[IMSPF_WIND_PREM]
		, st.[IMSPF_FLOOD_PREM]
		, st.[IMSPF_EARTHQUAKE_PREM]
		, st.[IMSPF_EB_PREM]
		, st.[IMBR_IM7055]
		, st.[IMBR_IM7059]
		, st.[IMBR_IM7062]
		, st.[IMBR_IM7080]
		, st.[IMBR_IM7086]
		, st.[IMBR_IM7095]
		, st.[IMBR_IM7007]
		, st.[IMBR_IM7032]
		, st.[IMBR_IM7033]
		, st.[IMBR_CO1072]
		, st.[IMCE_IM7055]
		, st.[IMCE_IM7059]
		, st.[IMCE_IM7062]
		, st.[IMCE_IM7080]
		, st.[IMCE_IM7086]
		, st.[IMCE_IM7095]
		, st.[IMCE_IM7007]
		, st.[IMCE_IM7032]
		, st.[IMCE_IM7033]
		, st.[IMCE_CO1072]
		, st.[IMEXH_IM7509]
		, st.[IMEXH_IM7513]
		, st.[IMMBP_IM7507]
		, st.[IMMEF_IM7514]
		, st.[IMMEF_IM7517]
		, st.[IMMTC_IM7455]
		, st.[IMMTC_IM7456]
		, st.[IMMTC_IM7469]
		, st.[IMMTC_IM7472]
		, st.[IMMTC_IM7486]
		, st.[IMWLL_IM7655]
		, st.[IMWLL_IM7667]
		, st.[IMWLL_IM7672]
		, st.[IMWLL_IM7675]
		, st.[IMSPF_IM7506]
		, st.[IMBR_CLASSIFICATION]
		, st.[IMCOP_CLASSIFICATION]
		, st.[IMCE_CLASSIFICATION]
		, st.[IMEF_CLASSIFICATION]
		, st.[IMMEF_CLASSIFICATION]
		, st.[IMMTC_CLASSIFICATION]
		, st.[IMWLL_CLASSIFICATION]
		, st.[IMSPF_CLASSIFICATION]
		, st.[IMMBP_CLASSIFICATION]
		, st.[IMBR_CONSTRUCTION_TYPE]
		, st.[IMCOP_CONSTRUCTION_TYPE]
		, st.[IMWLL_CONSTRUCTION_TYPE]
		, st.[IMBR_PROTECTION_CLASS]
		, st.[IMCOP_PROTECTION_CLASS]
		, st.[IMWLL_PROTECTION_CLASS]
		, st.[IMPKG_PRODUCT]
		, st.[IMPKG_TRIA]
		, st.[IMCOP_CO_1051_FLOOD_COVERAGE]
		, st.[IMCOP_CO_1051_FLOOD_OCC_LMT]
		, st.[IMCOP_CO_1051_EARTHQUAKE_COV]
		, st.[IMCOP_CO_1051_EQ_OCC_LMT]

  FROM [AW_SRC].[darwin].[DW_POLICY_IMPKG2] as st
	LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
			AND att_plcy.END_DATE = '12/31/9999'
	WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
					FROM  [AW_SRC].[darwin].[DW_POLICY_IMPKG2] y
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

