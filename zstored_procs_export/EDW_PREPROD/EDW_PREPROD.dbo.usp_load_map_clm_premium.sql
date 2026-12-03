-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_clm_premium


CREATE PROCEDURE dbo.usp_load_map_clm_premium
AS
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 


        DELETE  EDW_PREPROD..MAP_CLM_EDW
        WHERE   BE_ID LIKE 'p%'
                OR CLAIM_SOURCE = 'PREMIUM';

        INSERT  INTO EDW_PREPROD..MAP_CLM_EDW
                ( BE_ID ,
                  CLM ,
                  CLM_SECT ,
                  START_DATE ,
                  END_DATE ,
                  CLM_TYP ,
                  CLM_STAT ,
                  DT_LOSS_QUAL ,
                  LVL1_CAT ,
                  LVL2_CAT ,
                  LVL3_CAT ,
                  HNDL_BRNCH ,
                  ORIGIN_BRCH ,
                  SBRGTN ,
                  DNL_RSN ,
                  ACTN ,
                  INTGRTD_OCC ,
                  LOSS_AREA ,
                  NRTV_GRP ,
                  LOSS_ANAL2 ,
                  LOSS_ANAL3 ,
                  LOSS_ANAL4 ,
                  CLM_HNDLR ,
                  CLAIMANT ,
                  LOSS_CAUSE ,
                  CLM_TYP_NAME ,
                  CLM_TYPE_CD ,
                  CLM_STAT_NAME ,
                  CLM_STATUS_CD ,
                  DT_LOSS_QUAL_NAME ,
                  DT_LOSS_QUAL_CD ,
                  LOSS_CAUSE_NAME ,
                  LOSS_CAUSE_CD ,
                  ORIGIN_BRCH_NAME ,
                  ORIGIN_BRCH_CD ,
                  SBRGTN_NAME ,
                  SBRGTN_CD ,
                  DNL_RSN_NAME ,
                  DNL_RSN_CD ,
                  ACTN_NAME ,
                  ACTN_CD ,
                  INTGRTD_OCC_NAME ,
                  INTGRTD_OCC_CD ,
                  LOSS_AREA_NAME ,
                  LOSS_AREA_CD ,
                  NRTV_GRP_NAME ,
                  NRTV_GRP_CD ,
                  LOSS_ANAL2_NAME ,
                  LOSS_ANAL2_CD ,
                  LOSS_ANAL3_NAME ,
                  LOSS_ANAL3_CD ,
                  LOSS_ANAL4_NAME ,
                  LOSS_ANAL4_CD ,
                  LVL1_CAT_NAME ,
                  LVL1_CAT_CD ,
                  LVL1_CAT_QUAL ,
                  LVL2_CAT_NAME ,
                  LVL2_CAT_CD ,
                  LVL2_CAT_QUAL ,
                  LVL3_CAT_NAME ,
                  LVL3_CAT_CD ,
                  LVL3_CAT_QUAL ,
                  CLM_HNDLR_NAME ,
                  CLM_HNDLR_CD ,
                  CLAIMANT_NAME ,
                  CLMT_CODE ,
                  CLMT_LGL_NAME ,
                  CLMT_ADDR ,
                  CLMT_ADDR_LINE1 ,
                  CLMT_ADDR_LINE2 ,
                  CLMT_ADDR_LINE3 ,
                  CLMT_ADDR_LINE4 ,
                  CLMT_ADDR_LINE5 ,
                  CLMT_D_AND_B ,
                  CLMT_DOM_RGN_CD ,
                  CLMT_DOM_REG_NM ,
                  CLMT_MKT_CAP ,
                  CLMT_DOM_CTRY_CD ,
                  CLMT_DOM_CTRY_NM ,
                  CLMT_DOM_ST_CD ,
                  CLMT_DOM_ST_NM ,
                  CLMT_PHONE_NBR ,
                  CLMT_ANN_REV ,
                  CLMT_FORTUNE_500 ,
                  CLMT_ADDR_NM ,
                  CLMT_POST_CD ,
                  CLMT_NAIC ,
                  CLMT_FAX_NBR ,
                  HNDL_BRNCH_NAME ,
                  HNDL_BRNCH_CD ,
                  CLM_NAME ,
                  CLM_CD ,
                  DT_LAST_UPDT ,
                  NEXT_RVW_DT ,
                  ADVSD_DT ,
                  LOSS_BRKR_REF1 ,
                  LOSS_BRKR_REF2 ,
                  DT_LAST_MVMT ,
                  CLAIM_CLOSED_DATE ,
                  EVNT_DT ,
                  ATTCH_DT ,
                  CLM_MSTR_REF ,
                  DT_LOSS_FROM ,
                  DT_LOSS_TO ,
                  DT_LAST_SEEN ,
                  ADVISE_TYPE_QUALIFIER ,
                  MSTR_PLCY_PARENT ,
                  AUTH_BY ,
                  FRST_MVMT_LST_MVD ,
                  SCND_MVMT_LST_MVD ,
                  THRD_MVMT_LST_MVD ,
                  AUTH_BY_NAME ,
                  AUTHORIZED_BY_CODE ,
                  CLM_SECT_NAME ,
                  CLM_SECT_CD ,
                  MJR_PART_TYPE_CD ,
                  UA_LN_TYPE ,
                  PART_GRP_NBR ,
                  MJR_PART_TYPE ,
                  FRST_MVMT_LST_MVD_NAME ,
                  FRST_MVMT_LST_MVD_CD ,
                  SCND_MVMT_LST_MVD_NAME ,
                  SCND_MVMT_LST_MVD_CD ,
                  THRD_MVMT_LST_MVD_NAME ,
                  THRD_MVMT_LST_MVD_CD ,
                  CLAIM_SOURCE,
				  ACCIDENT_DATE /* added as per SG Actuary team's request*/
                )
                SELECT  be_id ,
                        clm ,
                        clm_sect ,
                        start_date ,
                        end_date ,
                        CLM_TYP ,
                        CLM_STAT ,
                        DT_LOSS_QUAL ,
                        LVL1_CAT ,
                        LVL2_CAT ,
                        LVL3_CAT ,
                        HNDL_BRNCH ,
                        ORIGIN_BRCH ,
                        SBRGTN ,
                        DNL_RSN ,
                        ACTN ,
                        INTGRTD_OCC ,
                        LOSS_AREA ,
                        NRTV_GRP ,
                        LOSS_ANAL2 ,
                        LOSS_ANAL3 ,
                        LOSS_ANAL4 ,
                        CLM_HNDLR ,
                        CLAIMANT ,
                        LOSS_CAUSE ,
                        CLM_TYP_NAME ,
                        CLM_TYPE_CD ,
                        CLM_STAT_NAME ,
                        CLM_STATUS_CD ,
                        DT_LOSS_QUAL_NAME ,
                        DT_LOSS_QUAL_CD ,
                        LOSS_CAUSE_NAME ,
                        LOSS_CAUSE_CD ,
                        ORIGIN_BRCH_NAME ,
                        ORIGIN_BRCH_CD ,
                        SBRGTN_NAME ,
                        SBRGTN_CD ,
                        DNL_RSN_NAME ,
                        DNL_RSN_CD ,
                        ACTN_NAME ,
                        ACTN_CD ,
                        INTGRTD_OCC_NAME ,
                        INTGRTD_OCC_CD ,
                        LOSS_AREA_NAME ,
                        LOSS_AREA_CD ,
                        NRTV_GRP_NAME ,
                        NRTV_GRP_CD ,
                        LOSS_ANAL2_NAME ,
                        LOSS_ANAL2_CD ,
                        LOSS_ANAL3_NAME ,
                        LOSS_ANAL3_CD ,
                        LOSS_ANAL4_NAME ,
                        LOSS_ANAL4_CD ,
                        LVL1_CAT_NAME ,
                        LVL1_CAT_CD ,
                        LVL1_CAT_QUAL ,
                        LVL2_CAT_NAME ,
                        LVL2_CAT_CD ,
                        LVL2_CAT_QUAL ,
                        LVL3_CAT_NAME ,
                        LVL3_CAT_CD ,
                        LVL3_CAT_QUAL ,
                        CLM_HNDLR_NAME ,
                        CLM_HNDLR_CD ,
                        CLAIMANT_NAME ,
                        CLMT_CODE ,
                        CLMT_LGL_NAME ,
                        CLMT_ADDR ,
                        CLMT_ADDR_LINE1 ,
                        CLMT_ADDR_LINE2 ,
                        CLMT_ADDR_LINE3 ,
                        CLMT_ADDR_LINE4 ,
                        CLMT_ADDR_LINE5 ,
                        CLMT_D_AND_B ,
                        CLMT_DOM_RGN_CD ,
                        CLMT_DOM_REG_NM ,
                        CLMT_MKT_CAP ,
                        CLMT_DOM_CTRY_CD ,
                        CLMT_DOM_CTRY_NM ,
                        CLMT_DOM_ST_CD ,
                        CLMT_DOM_ST_NM ,
                        CLMT_PHONE_NBR ,
                        CLMT_ANN_REV ,
                        CLMT_FORTUNE_500 ,
                        CLMT_ADDR_NM ,
                        CLMT_POST_CD ,
                        CLMT_NAIC ,
                        CLMT_FAX_NBR ,
                        HNDL_BRNCH_NAME ,
                        HNDL_BRNCH_CD ,
                        CLM_NAME ,
                        CLM_CD ,
                        DT_LAST_UPDT ,
                        NEXT_RVW_DT ,
                        ADVSD_DT ,
                        LOSS_BRKR_REF1 ,
                        LOSS_BRKR_REF2 ,
                        DT_LAST_MVMT ,
                        CLAIM_CLOSED_DATE ,
                        EVNT_DT ,
                        ATTCH_DT ,
                        CLM_MSTR_REF ,
                        DT_LOSS_FROM ,
                        DT_LOSS_TO ,
                        DT_LAST_SEEN ,
                        ADVISE_TYPE_QUALIFIER ,
                        MSTR_PLCY_PARENT ,
                        AUTH_BY ,
                        FRST_MVMT_LST_MVD ,
                        SCND_MVMT_LST_MVD ,
                        THRD_MVMT_LST_MVD ,
                        AUTH_BY_NAME ,
                        AUTHORIZED_BY_CODE ,
                        CLM_SECT_NAME ,
                        CLM_SECT_CD ,
                        MJR_PART_TYPE_CD ,
                        UA_LN_TYPE ,
                        PART_GRP_NBR ,
                        MJR_PART_TYPE ,
                        FRST_MVMT_LST_MVD_NAME ,
                        FRST_MVMT_LST_MVD_CD ,
                        SCND_MVMT_LST_MVD_NAME ,
                        SCND_MVMT_LST_MVD_CD ,
                        THRD_MVMT_LST_MVD_NAME ,
                        THRD_MVMT_LST_MVD_CD ,
                        'PREMIUM' AS CLAIM_SOURCE,
					    DT_LOSS_FROM /* added as per SG Actuary team's request*/
                FROM    AW_STG.dbo.map_clm;

						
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

        SET @vs_user_message = 'Error: Loading table_name between '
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


