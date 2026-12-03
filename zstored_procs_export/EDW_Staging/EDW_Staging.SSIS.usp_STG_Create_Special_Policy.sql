-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Create_Special_Policy



CREATE PROCEDURE [SSIS].[usp_STG_Create_Special_Policy]
AS /*****************************************************************************
	**		Name:	SSIS.usp_STG_Create_Special_Policy
	
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

--Vikram Bade 13-Apr-2012 - Added Specific Columns to the Insert Statement as we have a new column added PLCY_CD to this table
--For Procede and this is not being added here.
--Tom Pickrell 25-Feb-2013 - Load TXN_PROD_DEPT_CD as C5 and TXN_PROD_DEPT_NM as Program Business in rs_direct_underwriting
--Tom Pickrell 13-Mar-2015 - [solvency_II_regulatory_key] = 1444 in rs_direct_underwriting
--Tom Pickrell 19-Mar-2015 - [BUSINESSTYPECODE] = 'S' in rs_direct_underwriting
	**
	**
	******************************************************************************/

    SET NOCOUNT ON;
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
		
        DELETE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        WHERE   BE_ID LIKE 'H%';

        INSERT  INTO [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT]
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [UL] ,
                  [BRCH_GRP] ,
                  [BRCH_GRP_NAME] ,
                  [BRCHGRP_CD] ,
                  [HIGHLVL_BRKRGRP] ,
                  [HIGHLVL_BRKRGRP_NAME] ,
                  [HIGHLVL_BRKRGRP_CD] ,
                  [SKELETON_RISK_FLG] ,
                  [SKELETON_RISK_FLG_NAME] ,
                  [SKELETON_RISK_FLG_CD] ,
                  [AUTHORIZED_FLG] ,
                  [AUTHORIZED_FLG_NAME] ,
                  [AUTHORIZED_FLG_CD] ,
                  [MASTERCLASS1] ,
                  [MASTERCLASS1_NAME] ,
                  [MASTERCLASS1_CD] ,
                  [RENEW_BUS] ,
                  [RENEW_BUS_NAME] ,
                  [RENEW_BUS_CD] ,
                  [ASSMD_DIRECT] ,
                  [ASSMD_DIRECT_NAME] ,
                  [ASSMD_DIRECT_CD] ,
                  [RISK_LOC_REG] ,
                  [RISK_LOC_REG_NAME] ,
                  [RISK_LOC_REG_CD] ,
                  [RISK_LOC_CTRY] ,
                  [RISK_LOC_CTRY_NAME] ,
                  [RISK_LOC_CTRY_CD] ,
                  [RISK_LOC_ST] ,
                  [RISK_LOC_ST_NAME] ,
                  [RISK_LOC_ST_CD] ,
                  [GEO_CLASS] ,
                  [GEO_CLASS_NAME] ,
                  [GEO_CLASS_CD] ,
                  [CONST] ,
                  [CONST_NAME] ,
                  [CONST_CD] ,
                  [PLCY_INTRNL_STAT] ,
                  [PLCY_INTRNL_STAT_NAME] ,
                  [PLCY_INTRNL_STAT_CD] ,
                  [PLCY_COV_TYPE] ,
                  [PLCY_COV_TYPE_NAME] ,
                  [PLCY_COV_TYPE_CD] ,
                  [INWD_OTWD] ,
                  [INWD_OTWD_NAME] ,
                  [INWD_OTWD_CD] ,
                  [PLCY_TYPE] ,
                  [PLCY_TYPE_NAME] ,
                  [PLCY_TYPE_CD] ,
                  [NEW_RENEW] ,
                  [NEW_RENEW_NAME] ,
                  [NEW_RENEW_CD] ,
                  [PLCY_FORM] ,
                  [PLCY_FORM_NAME] ,
                  [PLCY_FORM_CD] ,
                  [PLCY_TERM] ,
                  [PLCY_TERM_NAME] ,
                  [PLCY_TERM_CD] ,
                  [PROD] ,
                  [PROD_NAME] ,
                  [PROD_CD] ,
                  [CANC_TERM] ,
                  [CANC_TERM_NAME] ,
                  [CANC_TERM_CD] ,
                  [REASON] ,
                  [REASON_NAME] ,
                  [REASON_CD] ,
                  [INST_FREQ] ,
                  [INST_FREQ_NAME] ,
                  [INST_FREQ_CD] ,
                  [PLCY_STAT] ,
                  [PLCY_STAT_NAME] ,
                  [PLCY_STAT_CD] ,
                  [PLCY_REC_TYPE] ,
                  [PLCY_REC_TYPE_NAME] ,
                  [PLCY_REC_TYPE_CD] ,
                  [CTRY_OF_ORIG] ,
                  [CTRY_OF_ORIG_NAME] ,
                  [CTRY_OF_ORIG_CD] ,
                  [NBR_OF_INST] ,
                  [NBR_OF_INST_NAME] ,
                  [NBR_OF_INST_CD] ,
                  [LOB] ,
                  [LOB_NAME] ,
                  [LOB_CD] ,
                  [PUC] ,
                  [PUC_NAME] ,
                  [PUC_CD] ,
                  [PROD_GRP] ,
                  [PROD_GRP_NAME] ,
                  [PROD_GRP_CD] ,
                  [UW] ,
                  [UW_NAME] ,
                  [UW_FIRST_NM] ,
                  [UW_LAST_NM] ,
                  [UW_CD] ,
                  [U_A] ,
                  [U_A_NAME] ,
                  [U_A_FIRST_NM] ,
                  [U_A_LAST_NM] ,
                  [U_A_CD] ,
                  [INSRD] ,
                  [INSRD_NAME] ,
                  [INSRD_REG] ,
                  [INSRD_CTRY] ,
                  [INSRD_ST] ,
                  [INSRD_NAIC] ,
                  [INSRD_LEGAL_NM] ,
                  [INSRD_ADDR_NM] ,
                  [INSRD_ADDR] ,
                  [INSRED_POSTAL_CD] ,
                  [INSRD_FORTUNE_500] ,
                  [INSRD_MKT_CAP] ,
                  [INSRD_ANN_REV] ,
                  [INSRD_D_AND_B] ,
                  [INSRD_PHONE_NBR] ,
                  [INSRD_FAX_NBR] ,
                  [INSRD_CD] ,
                  [ASSRD] ,
                  [ASSRD_NAME] ,
                  [ASSRD_ADDR_1] ,
                  [ASSRD_ADDR_2] ,
                  [ASSRD_ADDR_3] ,
                  [ASSRD_ADDR_4] ,
                  [ASSRD_ADDR_5] ,
                  [ASSRD_REG] ,
                  [ASSRD_CTRY] ,
                  [ASSRD_ST] ,
                  [ASSRD_NAIC] ,
                  [ASSRD_LEGAL_NM] ,
                  [ASSRD_ADDR_NM] ,
                  [ASSRD_ADDR] ,
                  [ASSRD_POSTAL_CD] ,
                  [ASSRD_FORTUNE_500] ,
                  [ASSRD_MKT_CAP] ,
                  [ASSRD_ANN_REV] ,
                  [ASSRD_D_AND_B] ,
                  [ASSRD_PHONE_NBR] ,
                  [ASSRD_NFP_FLG] ,
                  [ASSRD_FAX_NBR] ,
                  [ASSRD_CD] ,
                  [ASSR_RPII_FLG] ,
                  [ASSURED_TOTAL_REVENUE] ,
                  [ASSURED_GENERAL_2] ,
                  [ASSURED_GENERAL_1] ,
                  [REASSRD] ,
                  [REASSRD_NAME] ,
                  [REASSRD_REG] ,
                  [REASSRD_CTRY] ,
                  [REASSRD_ST] ,
                  [REASSRD_NAIC] ,
                  [REASSRD_LEGAL_NM] ,
                  [REASSRD_ADDR_NM] ,
                  [REASSRD_ADDR] ,
                  [REASSRD_POSTAL_CD] ,
                  [REASSRD_FORTUNE_500] ,
                  [REASSRD_MKT_CAP] ,
                  [REASSRD_ANN_REV] ,
                  [REASSRD_D_AND_B] ,
                  [REASSRD_PHONE_NBR] ,
                  [REASSRD_FAX_NBR] ,
                  [REASSRD_NFP_FLG] ,
                  [REASSRD_CODE] ,
                  [REASSURED_RPII_FLAG] ,
                  [REASSURED_GENERAL_1] ,
                  [REASSURED_GENERAL_2] ,
                  [REASSURED_TOTAL_REVENUE] ,
                  [RSC] ,
                  [RSC_NAME] ,
                  [RSC_REG] ,
                  [RSC_OTRY] ,
                  [RSC_ST] ,
                  [RSC_NAIC] ,
                  [RSC_LEGAL_NM] ,
                  [RSC_ADDR_NM] ,
                  [RSC_ADDR] ,
                  [RSC_POSTAL_CD] ,
                  [RSC__FORTUNE_500] ,
                  [RSC_MKT_CAP] ,
                  [RSC_ANN_REV] ,
                  [RSC_D_AND_B] ,
                  [RSC_PHONE_NBR] ,
                  [RSC_FAX_NBR] ,
                  [RSC_CD] ,
                  [ORIG_BRKR] ,
                  [ORIG_BRKR_NAME] ,
                  [ORIG_BRKR_ADDR_1] ,
                  [ORIG_BRKR_ADDR_2] ,
                  [ORIG_BRKR_CITY] ,
                  [ORIG_BRKR_POSTAL_CD] ,
                  [ORIG_BRKR_CTRY] ,
                  [ORIG_BRKR_PHONE_NBR] ,
                  [ORIG_BRKR_FAX_NBR] ,
                  [ORIG_BRKR_CD] ,
                  [CAPTIVE] ,
                  [CAPTIVE_NAME] ,
                  [CAPTIVE_STREET_1] ,
                  [CAPTIVE_STREET_2] ,
                  [CAPTIVE_CITY] ,
                  [CAPTIVE_ST] ,
                  [CAPTIVE_POSTAL_CD] ,
                  [CAPTIVE_CTRY] ,
                  [CAPTIVE_CD] ,
                  [BRKR_CONT] ,
                  [BRKR_CONT_NAME] ,
                  [BRKR_CONT_COMP_CD] ,
                  [BRKR_CONT_COMP_NM] ,
                  [BRKR_CONT_CD] ,
                  [ORIG_BRKR_CONT_CD] ,
                  [MSTR_PLCY] ,
                  [MSTR_PLCY_NAME] ,
                  [MSTR_PLCY_CD] ,
                  [MSTR_PLCY_TYPE] ,
                  [MSTR_PLCY_MTYPES] ,
                  [MSTR_PLCY_1] ,
                  [MSTR_PLCY_NAME_1] ,
                  [MSTR_PLCY_CD_1] ,
                  [MSTR_PLCY_TYPE_1] ,
                  [MSTR_PLCY_MTYPES_1] ,
                  [MSTR_PLCY_2] ,
                  [MSTR_PLCY_NAME_2] ,
                  [MSTR_PLCY_CD_2] ,
                  [MSTR_PLCY_TYPE_2] ,
                  [MSTR_PLCY_MTYPES_2] ,
                  [MSTR_PLCY_3] ,
                  [MSTR_PLCY_NAME_3] ,
                  [MSTR_PLCY_CD_3] ,
                  [MSTR_PLCY_TYPE_3] ,
                  [MSTR_PLCY_MTYPES_3] ,
                  [PLCY_SECT_DET] ,
                  [PLCY] ,
                  [PLCY_NAME] ,
                  [PLCY_ENDRSMNT_NUM] ,
                  [PLCY_NBR] ,
                  [PLCY_RENEW_OF] ,
                  [LAST_UPDT_DT] ,
                  [AWAC_PCT_SHARE] ,
                  [COMM_P_1] ,
                  [INCEPT__1] ,
                  [EXP__1] ,
                  [WRTTN_DT] ,
                  [RECVD_DT] ,
                  [BOUND_DT] ,
                  [QUOTE_DT] ,
                  [PENDLIT_DT] ,
                  [PLCY_CD] ,
                  [UW__1] ,
                  [PLCY_ADMITTED_FLAG] ,
                  [PLCY_SECT] ,
                  [PLCY_SECT_NAME] ,
                  [SECT_STAT] ,
                  [SECT_TYPE] ,
                  [PLCY_SECT_CD] ,
                  [COV] ,
                  [BRKRGRP] ,
                  [BRKRGRP_NAME] ,
                  [BRKRGRP_CD] ,
                  [BRANCH] ,
                  [BRANCH_NAME] ,
                  [BRANCH_CD] ,
                  [PROD_DEPT] ,
                  [PROD_DEPT_NAME] ,
                  [PROD_DEPT_CD] ,
                  [ASLOB] ,
                  [ASLOB_NAME] ,
                  [ASLOB_CODE] ,
                  [NYFTZ] ,
                  [BRKR] ,
                  [BRKR_NAME] ,
                  [BRKR_ADDR_LN_5] ,
                  [BRKR_ADDR_LN_1] ,
                  [BRKR_RPII_FLG] ,
                  [BRKR_ADDR_LN_2] ,
                  [BRKR_ADDR_LN_3] ,
                  [BRKR_ADDR_LN_4] ,
                  [BRKR_REG] ,
                  [BRKR_CTRY] ,
                  [BRKR_LEGAL_NM] ,
                  [BRKR_ADDR] ,
                  [BRKR_POSTAL_CD] ,
                  [BRKR_PHONE_NBR] ,
                  [BRKR_FAX_NBR] ,
                  [BRKR_FORTUNE_500] ,
                  [BRKR_MKT_CAP] ,
                  [BRKR_ANN_REV] ,
                  [BRKR_D_AND_B] ,
                  [BRKR_ST] ,
                  [BRKR_ADDR_NM] ,
                  [BRKR_CD] ,
                  [BRKR_NAIC] ,
                  [BROKER_GENERAL_1] ,
                  [BROKER_GENERAL_2] ,
                  [BROKER_TOTAL_REVENUE] ,
                  [SECT] ,
                  [SECT_NAME] ,
                  [SECT_CD] ,
                  [WRDNG] ,
                  [LOSSADJUSTER] ,
                  [SUBJ] ,
                  [PLCY_LOB] ,
                  [PLCY_LOB_NAME] ,
                  [PLCY_LOB_CD] ,
                  [PLCY_PUC] ,
                  [PLCY_PUC_NAME] ,
                  [PLCY_PUC_CD] ,
                  [PLCY_PROD_GRP] ,
                  [PLCY_PROD_GRP_NAME] ,
                  [PLCY_PROD_GRP_CD] ,
                  [PLCY_PROD_DEPT] ,
                  [PLCY_PROD_DEPT_NAME] ,
                  [PLCY_PROD_DEPT_CD] ,
                  [PLCY_PROD_SECT] ,
                  [PLCY_PROD_SECT_NAME] ,
                  [PLCY_PROD_SECT_CD] ,
                  [RISK_LOC_CTRY_PARENT] ,
                  [RISK_LOC_ST_PARENT] ,
                  [RISK_LOC_REG_PARENT] ,
                  [BROKER_EMAIL],policy_source,source_key
                )
                SELECT  * ,'GENIUS' ,2
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT_SPECIAL;

	-- broker group update
	UPDATE  mpr
        SET     
		HIGHLVL_BRKRGRP = mb.RBGCode ,
                HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                BRKRGRP = mb.BGCode ,
                BRKRGRP_NAME = mb.MasterBrokerGroup ,
                BRKRGRP_CD = mb.BGCode

        FROM    EDW_PREPROD.dbo.[MAP_POLICY_DIRECT] mpr
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default
		WHERE	mpr.policy_source in ('GENIUS','OPENBOX','WEBSURE','PREMIUM')
		AND		(
		ISNULL(HIGHLVL_BRKRGRP,'') <> ISNULL(mb.RBGCode,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_NAME,'') <> ISNULL(mb.BrokerGroupRegion,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_CD,'') <> ISNULL(mb.RBGCode,'') COLLATE DATABASE_DEFAULT OR
		ISNULL(BRKRGRP,'') <> ISNULL(mb.BGCode,'') COLLATE database_default OR
		ISNULL(BRKRGRP_NAME,'') <> ISNULL(mb.MasterBrokerGroup,'') COLLATE database_default OR
		ISNULL(BRKRGRP_CD,'') <> ISNULL(mb.BGCode,'') COLLATE database_default
		)

	UPDATE  mpr
        SET     
		HIGHLVL_BRKRGRP = mb.RBGCode ,
                HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                BRKRGRP = mb.BGCode ,
                BRKRGRP_NAME = mb.MasterBrokerGroup ,
                BRKRGRP_CD = mb.BGCode

        FROM    EDW_PREPROD.dbo.[MAP_POLICY_DIRECT] mpr
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default
		WHERE	mpr.policy_source not in ('GENIUS','OPENBOX','WEBSURE','PREMIUM','DRAGON','VAULT')
		AND		(
		ISNULL(HIGHLVL_BRKRGRP_CD,'') <> ISNULL(mb.RBGCode,'') COLLATE DATABASE_DEFAULT OR
		ISNULL(BRKRGRP_CD,'') <> ISNULL(mb.BGCode,'') COLLATE database_default
		)

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

