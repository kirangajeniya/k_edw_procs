-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMPKG


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMPKG
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMPKG
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMPKG.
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


-- LOOKUP_DRAGON_POLICY_IMPKG

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMPKG];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMPKG]
           (	
           	[PLCY_NBR]
		   ,[SUBID]
		   ,[DRAGON_OBJECT_ID]
		   ,[USER_SESSION_ID]
		   ,[TRANSACTION_ID]
		   ,[TIMESTAMP]
		   ,[IMPKG_PREMIUM]
		   ,[IMBR_PREMIUM]
		   ,[IMCOP_PREMIUM]
		   ,[IMCE_PREMIUM]
		   ,[IMEF_PREMIUM]
		   ,[IMMEF_PREMIUM]
		   ,[IMMTC_PREMIUM]
		   ,[IMWLL_PREMIUM]
		   ,[IMSPF_PREMIUM]
		   ,[IMMBP_PREMIUM]
		   ,[IMBR_7055_CATAS_LMT]
		   ,[IMBR_7086_EQ_OCC_MAIN_LMT]
		   ,[IMBR_7086_EQ_OCC_SUB_PCL_LMT]
		   ,[IMBR_7086_EQ_OCC__SUB_AGG_LMT]
		   ,[IMBR_7086_FLD_OCC_SUB_PCL_LMT]
		   ,[IMBR_7086_FLD_OCC_SUB_AGG_LMT]
		   ,[IMBR_7086_FLD_OCC_OVE_AGG_LMT]
		   ,[IMBR_7080_ADD_CON_EXP]
		   ,[IMBR_7080_ADD_SC_30D_LMT]
		   ,[IMBR_7080_ADD_SC_POCC]
		   ,[IMBR_7080_REN_INCM_30D_LMT]
		   ,[IMBR_7080_REN_INCM_POCC]
		   ,[IMBR_7080_INCM_COV_30D_LMT]
		   ,[IMBR_7080_INCM_COV_POCC]
		   ,[IMBR_7080_SEWER_BKP_COV]
		   ,[IMBR_7059_BLD_MATERIALS_LMT]
		   ,[IMBR_7059_EXISTING_BLD_LMT]
		   ,[IMBR_7059_CATAS_LMT]
		   ,[IMBR_7095_PRO_DMG_LMT]
		   ,[IMBR_7095_DEL_ADD_CON_EXP]
		   ,[IMBR_7095_DEL_ADD_30D_LMT]
		   ,[IMBR_7095_DEL_ADD_POCC]
		   ,[IMBR_7095_DEL_INCM_COV]
		   ,[IMBR_7095_DEL_REN_INCM]
		   ,[IMBR_7095_POLLS]
		   ,[IMBR_7095_DEL_WAIT_PERIOD]
		   ,[IMBR_7086_DEL_EQ_ADD_CON_EXP]
		   ,[IMBR_7086_DEL_EQ_ADD_SC]
		   ,[IMBR_7086_DEL_EQ_REN_INCM]
		   ,[IMBR_7086_DEL_EQ_INCM_COV]
		   ,[IMBR_7086_DEL_FLD_ADD_CON_EXP]
		   ,[IMBR_7086_DEL_FLD_ADD_SC]
		   ,[IMBR_7086_DEL_FLD_REN_INCM]
		   ,[IMBR_7086_DEL_FLD_INCM_COV]
		   ,[IMCOP_CATAS_LMT]
		   ,[IMCOP_BLD_PRO_LMT]
		   ,[IMCOP_BUSI_PERSONAL_PRO_LMT]
		   ,[IMCOP_COMB_BLANKET_LMT]
		   ,[IMCE_7007_CATAS_LMT]
		   ,[IMCE_7007_EQUIP_LMT]
		   ,[IMCE_7032_INCM_COV_LMT]
		   ,[IMEXH_7509_CATAS_LMT]
		   ,[IMEXH_7513_ANY_ONE_PREMISES]
		   ,[IMEXH_7513_ANY_ONE_OCC]
		   ,[IMMBP_7507_CATAS_LMT]
		   ,[IMMEF_7514_CATAS_LMT]
		   ,[IMMEF_7517_EQUIP_LR_OTH_LMT]
		   ,[IMMEF_7517_REN_REI_LMT]
		   ,[IMMEF_7517_REN_REI_WAIT_PERIOD]
		   ,[IMMTC_7455_7456_7457_CATAS_LMT]
		   ,[IMMTC_7455_7456_7457_PRO_VEH]
		   ,[IMMTC_7455_7456_ADD_DEBREM_EXP]
		   ,[IMMTC_7455_7456_7457_DEF_COSTS]
		   ,[IMMTC_7455_FRAUD_DECEIT]
		   ,[IMMTC_7455_CONTRACT_PENALTY]
		   ,[IMMTC_7455_EXPEDITING_EXP]
		   ,[IMMTC_7455_7456_FREIGHT_CHARGE]
		   ,[IMMTC_7455_MOVING_EQUIP]
		   ,[IMMTC_7455_7456_NEWLY_ACQ_TERM]
		   ,[IMMTC_7455_OFF_BOARD_ELECT]
		   ,[IMMTC_7455_ON_BOARD_ELECT]
		   ,[IMMTC_7455_ON_BOARD_EXPND_SUPP]
		   ,[IMMTC_7455_7456_POLL_CLEAN_REM]
		   ,[IMMTC_7455_REWARDS]
		   ,[IMMTC_7457_PRO_TERMINAL]
		   ,[IMSPF_7506_CATAS_LMT]
		   ,[IMWLL_7655_CATAS_LMT]
		   ,[IMWLL_7672_CATAS_LMT_SPOILAGE]
		   ,[IMWLL_7675_LMT_ALL_LOC_PROC]
		   ,[IMWLL_7675_TRANSIT_LMT_PROC]
		   ,[PACKAGE_POLICY_CATAS_LMT]
		   ,[IMBR_AOP_PD_DED]
		   ,[IMBR_EQ_A_CA_OR_WA_AK_HI]
		   ,[IMBR_EQ_B_ALL_OTH]
		   ,[IMBR_FLD_A_SFHA]
		   ,[IMBR_FLD_B_NAME_STORMS]
		   ,[IMBR_FLD_C_ALL_OTH]
		   ,[IMBR_WIND_A_TIER_1]
		   ,[IMBR_WIND_B_ALL_OTH]
		   ,[IMBR_DEL_COM]
		   ,[IMBR_EQP_BRK_TESTING]
		   ,[IMCOP_AOP_PD_DED]
		   ,[IMCOP_EQ_A_CA_OR_WA_AK_HI]
		   ,[IMCOP_EQ_B_ALL_OTH]
		   ,[IMCOP_FLD_A_SFHA]
		   ,[IMCOP_FLD_B_NAME_STORMS]
		   ,[IMCOP_FLD_C_ALL_OTH]
		   ,[IMCOP_WIND_A_TIER_1]
		   ,[IMCOP_WIND_B_ALL_OTH]
		   ,[IMCOP_INCM_DAYS]
		   ,[IMCOP_EQP_BRK_TESTING]
		   ,[IMCE_DED]
		   ,[IMCE_EQ_A_CA_OR_WA_AK_HI]
		   ,[IMCE_EQ_B_ALL_OTH]
		   ,[IMCE_FLD_A_SFHA]
		   ,[IMCE_FLD_B_NAME_STORMS]
		   ,[IMCE_FLD_C_ALL_OTH]
		   ,[IMCE_WIND_A_TIER_1]
		   ,[IMCE_WIND_B_ALL_OTH]
		   ,[IMEXH_7509_DED_AMT]
		   ,[IMEXH_7513_DED_AMT]
		   ,[IMMBP_7507_DED_AMT]
		   ,[IMMEF_7514_MOBILE_EQUIP_DED]
		   ,[IMMEF_7514_TOOL_DED]
		   ,[IMMEF_7517_DED_AMT_ELREN]
		   ,[IMMTC_7455_7456_7457_DED]
		   ,[IMSPF_7506_DED_AMT]
		   ,[IMWLL_7655_DED_AMT]
		   ,[IMWLL_7672_SPOILAGE_DED]
		   ,[IMWLL_7675_PROC_WORK_DED]
		)
		SELECT 
		  att_plcy.PLCY_NBR as PLCY_NBR
		  , st.[SUBID]
		  , st.[DRAGON_OBJECT_ID]
		  , st.[USER_SESSION_ID]
		  , st.[TRANSACTION_ID]
		  , st.[TIMESTAMP]
		  , st.[IMPKG_PREMIUM]
		  , st.[IMBR_PREMIUM]
		  , st.[IMCOP_PREMIUM]
		  , st.[IMCE_PREMIUM]
		  , st.[IMEF_PREMIUM]
		  , st.[IMMEF_PREMIUM]
		  , st.[IMMTC_PREMIUM]
		  , st.[IMWLL_PREMIUM]
		  , st.[IMSPF_PREMIUM]
		  , st.[IMMBP_PREMIUM]
		  , st.[IMBR_7055_CATAS_LMT]
		  , st.[IMBR_7086_EQ_OCC_MAIN_LMT]
		  , st.[IMBR_7086_EQ_OCC_SUB_PCL_LMT]
		  , st.[IMBR_7086_EQ_OCC__SUB_AGG_LMT]
		  , st.[IMBR_7086_FLD_OCC_SUB_PCL_LMT]
		  , st.[IMBR_7086_FLD_OCC_SUB_AGG_LMT]
		  , st.[IMBR_7086_FLD_OCC_OVE_AGG_LMT]
		  , st.[IMBR_7080_ADD_CON_EXP]
		  , st.[IMBR_7080_ADD_SC_30D_LMT]
		  , st.[IMBR_7080_ADD_SC_POCC]
		  , st.[IMBR_7080_REN_INCM_30D_LMT]
		  , st.[IMBR_7080_REN_INCM_POCC]
		  , st.[IMBR_7080_INCM_COV_30D_LMT]
		  , st.[IMBR_7080_INCM_COV_POCC]
		  , st.[IMBR_7080_SEWER_BKP_COV]
		  , st.[IMBR_7059_BLD_MATERIALS_LMT]
		  , st.[IMBR_7059_EXISTING_BLD_LMT]
		  , st.[IMBR_7059_CATAS_LMT]
		  , st.[IMBR_7095_PRO_DMG_LMT]
		  , st.[IMBR_7095_DEL_ADD_CON_EXP]
		  , st.[IMBR_7095_DEL_ADD_30D_LMT]
		  , st.[IMBR_7095_DEL_ADD_POCC]
		  , st.[IMBR_7095_DEL_INCM_COV]
		  , st.[IMBR_7095_DEL_REN_INCM]
		  , st.[IMBR_7095_POLLS]
		  , st.[IMBR_7095_DEL_WAIT_PERIOD]
		  , st.[IMBR_7086_DEL_EQ_ADD_CON_EXP]
		  , st.[IMBR_7086_DEL_EQ_ADD_SC]
		  , st.[IMBR_7086_DEL_EQ_REN_INCM]
		  , st.[IMBR_7086_DEL_EQ_INCM_COV]
		  , st.[IMBR_7086_DEL_FLD_ADD_CON_EXP]
		  , st.[IMBR_7086_DEL_FLD_ADD_SC]
		  , st.[IMBR_7086_DEL_FLD_REN_INCM]
		  , st.[IMBR_7086_DEL_FLD_INCM_COV]
		  , st.[IMCOP_CATAS_LMT]
		  , st.[IMCOP_BLD_PRO_LMT]
		  , st.[IMCOP_BUSI_PERSONAL_PRO_LMT]
		  , st.[IMCOP_COMB_BLANKET_LMT]
		  , st.[IMCE_7007_CATAS_LMT]
		  , st.[IMCE_7007_EQUIP_LMT]
		  , st.[IMCE_7032_INCM_COV_LMT]
		  , st.[IMEXH_7509_CATAS_LMT]
		  , st.[IMEXH_7513_ANY_ONE_PREMISES]
		  , st.[IMEXH_7513_ANY_ONE_OCC]
		  , st.[IMMBP_7507_CATAS_LMT]
		  , st.[IMMEF_7514_CATAS_LMT]
		  , st.[IMMEF_7517_EQUIP_LR_OTH_LMT]
		  , st.[IMMEF_7517_REN_REI_LMT]
		  , st.[IMMEF_7517_REN_REI_WAIT_PERIOD]
		  , st.[IMMTC_7455_7456_7457_CATAS_LMT]
		  , st.[IMMTC_7455_7456_7457_PRO_VEH]
		  , st.[IMMTC_7455_7456_ADD_DEBREM_EXP]
		  , st.[IMMTC_7455_7456_7457_DEF_COSTS]
		  , st.[IMMTC_7455_FRAUD_DECEIT]
		  , st.[IMMTC_7455_CONTRACT_PENALTY]
		  , st.[IMMTC_7455_EXPEDITING_EXP]
		  , st.[IMMTC_7455_7456_FREIGHT_CHARGE]
		  , st.[IMMTC_7455_MOVING_EQUIP]
		  , st.[IMMTC_7455_7456_NEWLY_ACQ_TERM]
		  , st.[IMMTC_7455_OFF_BOARD_ELECT]
		  , st.[IMMTC_7455_ON_BOARD_ELECT]
		  , st.[IMMTC_7455_ON_BOARD_EXPND_SUPP]
		  , st.[IMMTC_7455_7456_POLL_CLEAN_REM]
		  , st.[IMMTC_7455_REWARDS]
		  , st.[IMMTC_7457_PRO_TERMINAL]
		  , st.[IMSPF_7506_CATAS_LMT]
		  , st.[IMWLL_7655_CATAS_LMT]
		  , st.[IMWLL_7672_CATAS_LMT_SPOILAGE]
		  , st.[IMWLL_7675_LMT_ALL_LOC_PROC]
		  , st.[IMWLL_7675_TRANSIT_LMT_PROC]
		  , st.[PACKAGE_POLICY_CATAS_LMT]
		  , st.[IMBR_AOP_PD_DED]
		  , st.[IMBR_EQ_A_CA_OR_WA_AK_HI]
		  , st.[IMBR_EQ_B_ALL_OTH]
		  , st.[IMBR_FLD_A_SFHA]
		  , st.[IMBR_FLD_B_NAME_STORMS]
		  , st.[IMBR_FLD_C_ALL_OTH]
		  , st.[IMBR_WIND_A_TIER_1]
		  , st.[IMBR_WIND_B_ALL_OTH]
		  , st.[IMBR_DEL_COM]
		  , st.[IMBR_EQP_BRK_TESTING]
		  , st.[IMCOP_AOP_PD_DED]
		  , st.[IMCOP_EQ_A_CA_OR_WA_AK_HI]
		  , st.[IMCOP_EQ_B_ALL_OTH]
		  , st.[IMCOP_FLD_A_SFHA]
		  , st.[IMCOP_FLD_B_NAME_STORMS]
		  , st.[IMCOP_FLD_C_ALL_OTH]
		  , st.[IMCOP_WIND_A_TIER_1]
		  , st.[IMCOP_WIND_B_ALL_OTH]
		  , st.[IMCOP_INCM_DAYS]
		  , st.[IMCOP_EQP_BRK_TESTING]
		  , st.[IMCE_DED]
		  , st.[IMCE_EQ_A_CA_OR_WA_AK_HI]
		  , st.[IMCE_EQ_B_ALL_OTH]
		  , st.[IMCE_FLD_A_SFHA]
		  , st.[IMCE_FLD_B_NAME_STORMS]
		  , st.[IMCE_FLD_C_ALL_OTH]
		  , st.[IMCE_WIND_A_TIER_1]
		  , st.[IMCE_WIND_B_ALL_OTH]
		  , st.[IMEXH_7509_DED_AMT]
		  , st.[IMEXH_7513_DED_AMT]
		  , st.[IMMBP_7507_DED_AMT]
		  , st.[IMMEF_7514_MOBILE_EQUIP_DED]
		  , st.[IMMEF_7514_TOOL_DED]
		  , st.[IMMEF_7517_DED_AMT_ELREN]
		  , st.[IMMTC_7455_7456_7457_DED]
		  , st.[IMSPF_7506_DED_AMT]
		  , st.[IMWLL_7655_DED_AMT]
		  , st.[IMWLL_7672_SPOILAGE_DED]
		  , st.[IMWLL_7675_PROC_WORK_DED]

	  FROM [AW_SRC].[darwin].[DW_POLICY_IMPKG] as st
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_IMPKG] y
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

