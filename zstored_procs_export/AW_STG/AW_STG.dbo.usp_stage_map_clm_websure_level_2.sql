-- Database: AW_STG
-- Schema: dbo
-- Procedure: usp_stage_map_clm_websure_level_2


    CREATE PROCEDURE dbo.usp_stage_map_clm_websure_level_2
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

            DELETE  FROM dbo.map_clm
            WHERE   claim_level = 2;


            DECLARE @run_date AS DATETIME  = GETDATE();

            INSERT  INTO dbo.[map_clm]
                    ( [claim_level] ,
                      [BE_ID] ,
					  clm,
					  clm_sect,
                      [START_DATE] ,
                      [END_DATE] ,
                      [CLM_TYP] ,
                      [CLM_STAT] ,
                      [DT_LOSS_QUAL] ,
                      [LVL1_CAT] ,
                      [LVL2_CAT] ,
                      [LVL3_CAT] ,
                      [HNDL_BRNCH] ,
                      [ORIGIN_BRCH] ,
                      [SBRGTN] ,
                      [DNL_RSN] ,
                      [ACTN] ,
                      [INTGRTD_OCC] ,
                      [LOSS_AREA] ,
                      [NRTV_GRP] ,
                      [LOSS_ANAL2] ,
                      [LOSS_ANAL3] ,
                      [LOSS_ANAL4] ,
                      [CLM_HNDLR] ,
                      [CLAIMANT] ,
                      [LOSS_CAUSE] ,
                      [source_key] ,
                      [CLM_TYP_NAME] ,
                      [CLM_TYPE_CD] ,
                      [CLM_STAT_NAME] ,
                      [CLM_STATUS_CD] ,
                      [DT_LOSS_QUAL_NAME] ,
                      [DT_LOSS_QUAL_CD] ,
                      [LOSS_CAUSE_NAME] ,
                      [LOSS_CAUSE_CD] ,
                      [ORIGIN_BRCH_NAME] ,
                      [ORIGIN_BRCH_CD] ,
                      [SBRGTN_NAME] ,
                      [SBRGTN_CD] ,
                      [DNL_RSN_NAME] ,
                      [DNL_RSN_CD] ,
                      [ACTN_NAME] ,
                      [ACTN_CD] ,
                      [INTGRTD_OCC_NAME] ,
                      [INTGRTD_OCC_CD] ,
                      [LOSS_AREA_NAME] ,
                      [LOSS_AREA_CD] ,
                      [NRTV_GRP_NAME] ,
                      [NRTV_GRP_CD] ,
                      [LOSS_ANAL2_NAME] ,
                      [LOSS_ANAL2_CD] ,
                      [LOSS_ANAL3_NAME] ,
                      [LOSS_ANAL3_CD] ,
                      [LOSS_ANAL4_NAME] ,
                      [LOSS_ANAL4_CD] ,
                      [LVL1_CAT_NAME] ,
                      [LVL1_CAT_CD] ,
                      [LVL1_CAT_QUAL] ,
                      [LVL2_CAT_NAME] ,
                      [LVL2_CAT_CD] ,
                      [LVL2_CAT_QUAL] ,
                      [LVL3_CAT_NAME] ,
                      [LVL3_CAT_CD] ,
                      [LVL3_CAT_QUAL] ,
                      [CLM_HNDLR_NAME] ,
                      [CLM_HNDLR_CD] ,
                      [CLAIMANT_NAME] ,
                      [CLMT_CODE] ,
                      [CLMT_LGL_NAME] ,
                      [CLMT_ADDR] ,
                      [CLMT_ADDR_LINE1] ,
                      [CLMT_ADDR_LINE2] ,
                      [CLMT_ADDR_LINE3] ,
                      [CLMT_ADDR_LINE4] ,
                      [CLMT_ADDR_LINE5] ,
                      [CLMT_D_AND_B] ,
                      [CLMT_DOM_RGN_CD] ,
                      [CLMT_DOM_REG_NM] ,
                      [CLMT_MKT_CAP] ,
                      [CLMT_DOM_CTRY_CD] ,
                      [CLMT_DOM_CTRY_NM] ,
                      [CLMT_DOM_ST_CD] ,
                      [CLMT_DOM_ST_NM] ,
                      [CLMT_PHONE_NBR] ,
                      [CLMT_ANN_REV] ,
                      [CLMT_FORTUNE_500] ,
                      [CLMT_ADDR_NM] ,
                      [CLMT_POST_CD] ,
                      [CLMT_NAIC] ,
                      [CLMT_FAX_NBR] ,
                      [HNDL_BRNCH_NAME] ,
                      [HNDL_BRNCH_CD] ,
                      [CLM_NAME] ,
                      [CLM_CD] ,
                      [DT_LAST_UPDT] ,
                      [NEXT_RVW_DT] ,
                      [ADVSD_DT] ,
                      [LOSS_BRKR_REF1] ,
                      [LOSS_BRKR_REF2] ,
                      [DT_LAST_MVMT] ,
                      [CLAIM_CLOSED_DATE] ,
                      [EVNT_DT] ,
                      [ATTCH_DT] ,
                      [CLM_MSTR_REF] ,
                      [DT_LOSS_FROM] ,
                      [DT_LOSS_TO] ,
                      [DT_LAST_SEEN] ,
                      [ADVISE_TYPE_QUALIFIER] ,
					  --policy_level,
                      MSTR_PLCY_PARENT ,
                      --[EMP_CLM_HNDLR_CD] ,
                      --[ASSRD_CD] ,
                      --[USR_LAST_UPDT_CD] ,
                      --[DIARY_DUE_DT] ,
                      --[DIARY_FREQ] ,
                      --[DIARY_EMPLOYEE_NM]
					   --LEVEL 2 
                      [AUTH_BY] ,
                      [FRST_MVMT_LST_MVD] ,
                      [SCND_MVMT_LST_MVD] ,
                      [THRD_MVMT_LST_MVD] ,
                      [AUTH_BY_NAME] ,
                      [AUTHORIZED_BY_CODE] ,
                      [CLM_SECT_NAME] ,
                      [CLM_SECT_CD] ,
                      [MJR_PART_TYPE_CD] ,
                      [UA_LN_TYPE] ,
                      [PART_GRP_NBR] ,
                      [MJR_PART_TYPE] ,
                      [FRST_MVMT_LST_MVD_NAME] ,
                      [FRST_MVMT_LST_MVD_CD] ,
                      [SCND_MVMT_LST_MVD_NAME] ,
                      [SCND_MVMT_LST_MVD_CD] ,
                      [THRD_MVMT_LST_MVD_NAME] ,
                      [THRD_MVMT_LST_MVD_CD],
					
					--Claim Assured fields
					[CA],
					[CA_NAME],
					[CA_CD],
					[CA_ADDR_LINE5],
					[CA_POSTAL_CD],
					[CA_ADDR_LINE3],
					[CA_ADDR_LINE1],
					[CA_ADDR_NM],
					[CA_ADDR_LINE4],
					[CA_DOM_CTRY_NM],
					[CA_D_AND_B],
					[CA_FAX_NBR],
					[CA_PHONE_NBR],
					[CA_ANN_REV],
					[CA_MKT_CAP],
					[CA_NAIC],
					[CA_FORTUNE_500],
					[CA_ADDR],
					[CA_ADDR_LINE2],
					[CA_DOM_ST_NM],
					[CA_LGL_NM],
					[CA_DOM_RGN_NM]
					 )
                    SELECT  2 AS claim_level,
                            c_sec.[old_be_id] AS be_id,
                            c.CLM AS clm ,
                            c_sec.old_be_id AS clm_sect ,
                            c_sec.[start_date] ,
                            c_sec.[end_date] ,
                            c.[CLM_TYP] ,
                            c.[CLM_STAT] ,
                            c.[DT_LOSS_QUAL] ,
                            c.[LVL1_CAT] ,
                            c.[LVL2_CAT] ,
                            c.[LVL3_CAT] ,
                            c.[HNDL_BRNCH] ,
                            c.[ORIGIN_BRCH] ,
                            c.[SBRGTN] ,
                            c.[DNL_RSN] ,
                            c.[ACTN] ,
                            c.[INTGRTD_OCC] ,
                            c.[LOSS_AREA] ,
                            c.[NRTV_GRP] ,
                            c.[LOSS_ANAL2] ,
                            c.[LOSS_ANAL3] ,
                            c.[LOSS_ANAL4] ,
                            c.[CLM_HNDLR] ,
                            c.[CLAIMANT] ,
                            c.[LOSS_CAUSE] ,
                            c.[source_key] ,
                            c.[CLM_TYP_NAME] ,
                            c.[CLM_TYPE_CD] ,
                            c.[CLM_STAT_NAME] ,
                            c.[CLM_STATUS_CD] ,
                            c.[DT_LOSS_QUAL_NAME] ,
                            c.[DT_LOSS_QUAL_CD] ,
                            c.[LOSS_CAUSE_NAME] ,
                            c.[LOSS_CAUSE_CD] ,
                            c.[ORIGIN_BRCH_NAME] ,
                            c.[ORIGIN_BRCH_CD] ,
                            c.[SBRGTN_NAME] ,
                            c.[SBRGTN_CD] ,
                            c.[DNL_RSN_NAME] ,
                            c.[DNL_RSN_CD] ,
                            c.[ACTN_NAME] ,
                            c.[ACTN_CD] ,
                            c.[INTGRTD_OCC_NAME] ,
                            c.[INTGRTD_OCC_CD] ,
                            c.[LOSS_AREA_NAME] ,
                            c.[LOSS_AREA_CD] ,
                            c.[NRTV_GRP_NAME] ,
                            c.[NRTV_GRP_CD] ,
                            c.[LOSS_ANAL2_NAME] ,
                            c.[LOSS_ANAL2_CD] ,
                            c.[LOSS_ANAL3_NAME] ,
                            c.[LOSS_ANAL3_CD] ,
                            c.[LOSS_ANAL4_NAME] ,
                            c.[LOSS_ANAL4_CD] ,
                            c.[LVL1_CAT_NAME] ,
                            c.[LVL1_CAT_CD] ,
                            c.[LVL1_CAT_QUAL] ,
                            c.[LVL2_CAT_NAME] ,
                            c.[LVL2_CAT_CD] ,
                            c.[LVL2_CAT_QUAL] ,
                            c.[LVL3_CAT_NAME] ,
                            c.[LVL3_CAT_CD] ,
                            c.[LVL3_CAT_QUAL] ,
                            c.[CLM_HNDLR_NAME] ,
                            c.[CLM_HNDLR_CD] ,
                            c.[CLAIMANT_NAME] ,
                            c.[CLMT_CODE] ,
                            c.[CLMT_LGL_NAME] ,
                            c.[CLMT_ADDR] ,
                            c.[CLMT_ADDR_LINE1] ,
                            c.[CLMT_ADDR_LINE2] ,
                            c.[CLMT_ADDR_LINE3] ,
                            c.[CLMT_ADDR_LINE4] ,
                            c.[CLMT_ADDR_LINE5] ,
                            c.[CLMT_D_AND_B] ,
                            c.[CLMT_DOM_RGN_CD] ,
                            c.[CLMT_DOM_REG_NM] ,
                            c.[CLMT_MKT_CAP] ,
                            c.[CLMT_DOM_CTRY_CD] ,
                            c.[CLMT_DOM_CTRY_NM] ,
                            c.[CLMT_DOM_ST_CD] ,
                            c.[CLMT_DOM_ST_NM] ,
                            c.[CLMT_PHONE_NBR] ,
                            c.[CLMT_ANN_REV] ,
                            c.[CLMT_FORTUNE_500] ,
                            c.[CLMT_ADDR_NM] ,
                            c.[CLMT_POST_CD] ,
                            c.[CLMT_NAIC] ,
                            c.[CLMT_FAX_NBR] ,
                            c.[HNDL_BRNCH_NAME] ,
                            c.[HNDL_BRNCH_CD] ,
                            c.[CLM_NAME] ,
                            c.[CLM_CD] ,
                            c.[DT_LAST_UPDT] ,
                            c.[NEXT_RVW_DT] ,
                            c.[ADVSD_DT] ,
                            c.[LOSS_BRKR_REF1] ,
                            c.[LOSS_BRKR_REF2] ,
                            c.[DT_LAST_MVMT] ,
                            c.[CLAIM_CLOSED_DATE] ,
                            c.[EVNT_DT] ,
                            c.[ATTCH_DT] ,
                            c.[CLM_MSTR_REF] ,
                            c.[DT_LOSS_FROM] ,
                            c.[DT_LOSS_TO] ,
                            c.[DT_LAST_SEEN] ,
                            c.[ADVISE_TYPE_QUALIFIER] ,
                            --c.policy_level,
                            ISNULL(mp.old_BE_ID, '$NOOID') AS MSTR_PLCY_CD ,
                            --c.[EMP_CLM_HNDLR_CD] ,
                            --c.[ASSRD_CD] ,
                            --c.[USR_LAST_UPDT_CD] ,
                            --c.[DIARY_DUE_DT] ,
                            --c.[DIARY_FREQ] ,
                            --c.[DIARY_EMPLOYEE_NM]
					  -- attributes at level 2
                            auth_b.old_be_id AS [AUTH_BY] ,
                            fstmvt.old_be_id AS [FRST_MVMT_LST_MVD] ,
                            scndmvt.old_be_id AS [SCND_MVMT_LST_MVD] ,
                            thrdmvt.old_be_id AS [THRD_MVMT_LST_MVD] ,
                            auth_b.be_name AS [AUTH_BY_NAME] ,
                            auth_b.authorized_by_code AS [AUTHORIZED_BY_CODE]
					  --attributes from ATT_CLM_SECT  
                            ,
                            c_sec.be_name AS [CLM_SECT_NAME] ,
                            c_sec.CLM_SECT_cd AS [CLM_SECT_CD] ,
                            c_sec.MJR_PART_TYPE_CD AS [MJR_PART_TYPE_CD] ,
                            c_sec.UA_LN_TYPE AS [UA_LN_TYPE] ,
                            c_sec.PART_GRP_NBR AS [PART_GRP_NBR] ,
                            c_sec.MJR_PART_TYPE AS [MJR_PART_TYPE] ,
                            fstmvt.be_name AS [FRST_MVMT_LST_MVD_NAME] ,
                            fstmvt.frst_mvmt_lst_mvd_cd AS [FRST_MVMT_LST_MVD_CD] ,
                            scndmvt.be_name AS [SCND_MVMT_LST_MVD_NAME] ,
                            scndmvt.scnd_mvmt_lst_mvd_cd AS [SCND_MVMT_LST_MVD_CD] ,
                            thrdmvt.be_name AS [THRD_MVMT_LST_MVD_NAME] ,
                            thrdmvt.scnd_mvmt_lst_mvd_cd AS [THRD_MVMT_LST_MVD_CD] ,
							--Claim Assured fields
							c.CA,
							c.CA_NAME,
							c.CA_CD,
							c.CA_ADDR_LINE5,
							c.CA_POSTAL_CD,
							c.CA_ADDR_LINE3,
							c.CA_ADDR_LINE1,
							c.CA_ADDR_NM,
							c.CA_ADDR_LINE4,
							c.CA_DOM_CTRY_NM,
							c.CA_D_AND_B,
							c.CA_FAX_NBR,
							c.CA_PHONE_NBR,
							c.CA_ANN_REV,
							c.CA_MKT_CAP,
							c.CA_NAIC,
							c.CA_FORTUNE_500,
							c.CA_ADDR,
							c.CA_ADDR_LINE2,
							c.CA_DOM_ST_NM,
							c.CA_LGL_NM,
							c.CA_DOM_RGN_NM
							FROM    EDW_Staging.websure.ClaimSection stg_sec
                            JOIN EDW_PREPROD.cognos.ATT_MSTR_PLCY mp ON mp.MSTR_PLCY_CD = stg_sec.MSTR_PLCY_CD 
                            JOIN AW_STG.dbo.map_clm c ON stg_sec.CLM_CD = c.CLM_CD  
                                                          AND c.claim_level = 1
                                                            --AND c.END_DATE = '9999-12-31'	--??
                            LEFT JOIN EDW_PREPROD.cognos.att_CLM_SECT c_sec ON c_sec.CLM_SECT_cd = stg_sec.SECT_CD  
                                                              AND c_sec.end_date > @run_date
                                                              AND c_sec.start_date <= @run_date
                            LEFT JOIN EDW_PREPROD.cognos.att_auth_by auth_b ON auth_b.authorized_by_code = stg_sec.AUTH_BY_CD  
                                                              AND auth_b.end_date > @run_date
                                                              AND auth_b.start_date <= @run_date
                            LEFT JOIN EDW_PREPROD.cognos.att_frst_mvmt_lst_mvd fstmvt ON fstmvt.be_id = c_sec.FRST_MVMT_LST_MVD
                                                              AND fstmvt.end_date > @run_date
                                                              AND fstmvt.start_date <= @run_date
                            LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd scndmvt ON scndmvt.be_id = c_sec.SCND_MVMT_LST_MVD
                                                              AND scndmvt.end_date > @run_date
                                                              AND scndmvt.start_date <= @run_date
                            LEFT JOIN EDW_PREPROD.cognos.att_scnd_mvmt_lst_mvd thrdmvt ON thrdmvt.be_id = c_sec.THRD_MVMT_LST_MVD
                                                              AND thrdmvt.end_date > @run_date
                                                              AND thrdmvt.start_date <= @run_date; 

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

        -- EXEC EDW_PREPROD.cognos.usp_load_map_clm;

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
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

            SET @vs_user_message = ERROR_MESSAGE();
            SET @vn_error_severity = ERROR_SEVERITY();
            SET @vn_error_state = ERROR_STATE();

            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

        END CATCH;	


