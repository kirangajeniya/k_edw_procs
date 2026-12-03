-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_COV_EDW


CREATE PROCEDURE dbo.usp_load_ATT_COV_EDW
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN

        BEGIN TRY 
		            	
 					

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 				

            MERGE dbo.ATT_COV_EDW t
            USING
                 ( SELECT   old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            [cov_cd] ,
                            [mstr_plcy_cd] ,
                            [cov_endrsmt_num] ,
                            [cov_type] ,
                            [cov_cat] ,
                            [cov_start_dt] ,
                            [cov_end_dt] ,
                            [cov_limit_amt] ,
                            [cov_ded1] ,
                            [cov_ded2] ,
                            [cov_prem] ,
                            [cov_orig_curr] ,
                            [ded1_curr] ,
                            [ded2_curr] ,
                            [cov_limit_usd] ,
                            [cov_ded1_usd] ,
                            [cov_ded2_usd] ,
                            [cov_prem_usd] ,
                            [cov_prem_rt] ,
                            [cov_exch_rt] ,
                            [cov_rtng_basis_amt] ,
                            [cov_flg_1] ,
                            [cov_flg_2] ,
                            [cov_flg_3] ,
                            [cov_nbr_1] ,
                            [cov_ext_cd_1] ,
                            [cov_ext_cd_2] ,
                            [cov_ext_dt_1] ,
                            [cov_ext_dt_2] ,
                            [cov_ext_dt_3] ,
                            [cov_ext_dt_4] ,
                            [cov_ext_nbr_1] ,
                            [cov_ext_nbr_2] ,
                            [cov_ext_nbr_3] ,
                            [cov_ext_nbr_4] ,
                            [cov_ext_nbr_5] ,
                            [cov_ext_nbr_6] ,
                            [cov_ext_ref_1] ,
                            [cov_ext_ref_2] ,
                            [cov_nartve] ,
                            [nj_surplus] ,
                            [auditable] ,
                            [admitted] ,
                            [exempt] ,
                            [subprod_commission_pct] ,
                            [PLCY_CD],
                            a.old_be_id
                  FROM      [cognos].[att_cov] a
                  WHERE     a.end_date = '12-31-9999' 
				  AND       a.START_DATE >= @v_last_good_build_date-2
				  --AND      (a.source_key > 1 or a.source_key = 0)  -- Not needed any more.
                ) AS s
            ON t.BE_ID = s.old_be_id
            WHEN MATCHED 
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') THEN
				AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%' or t.BE_ID LIKE 'L%') THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         COV_CD = s.COV_CD ,
                         MSTR_PLCY_CD = s.MSTR_PLCY_CD ,
                         COV_ENDRSMT_NUM = s.COV_ENDRSMT_NUM ,
                         COV_TYPE = s.COV_TYPE ,
                         COV_CAT = s.COV_CAT ,
                         COV_START_DT = s.COV_START_DT ,
                         COV_END_DT = s.COV_END_DT ,
                         COV_LIMIT_AMT = s.COV_LIMIT_AMT ,
                         COV_DED1 = s.COV_DED1 ,
                         COV_DED2 = s.COV_DED2 ,
                         COV_PREM = s.COV_PREM ,
                         COV_ORIG_CURR = s.COV_ORIG_CURR ,
                         DED1_CURR = s.DED1_CURR ,
                         DED2_CURR = s.DED2_CURR ,
                         COV_LIMIT_USD = s.COV_LIMIT_USD ,
                         COV_DED1_USD = s.COV_DED1_USD ,
                         COV_DED2_USD = s.COV_DED2_USD ,
                         COV_PREM_USD = s.COV_PREM_USD ,
                         COV_PREM_RT = s.COV_PREM_RT ,
                         COV_EXCH_RT = s.COV_EXCH_RT ,
                         COV_RTNG_BASIS_AMT = s.COV_RTNG_BASIS_AMT ,
                         COV_FLG_1 = s.COV_FLG_1 ,
                         COV_FLG_2 = s.COV_FLG_2 ,
                         COV_FLG_3 = s.COV_FLG_3 ,
                         COV_NBR_1 = s.COV_NBR_1 ,
                         COV_EXT_CD_1 = s.COV_EXT_CD_1 ,
                         COV_EXT_CD_2 = s.COV_EXT_CD_2 ,
                         COV_EXT_DT_1 = s.COV_EXT_DT_1 ,
                         COV_EXT_DT_2 = s.COV_EXT_DT_2 ,
                         COV_EXT_DT_3 = s.COV_EXT_DT_3 ,
                         COV_EXT_DT_4 = s.COV_EXT_DT_4 ,
                         COV_EXT_NBR_1 = s.COV_EXT_NBR_1 ,
                         COV_EXT_NBR_2 = s.COV_EXT_NBR_2 ,
                         COV_EXT_NBR_3 = s.COV_EXT_NBR_3 ,
                         COV_EXT_NBR_4 = s.COV_EXT_NBR_4 ,
                         COV_EXT_NBR_5 = s.COV_EXT_NBR_5 ,
                         COV_EXT_NBR_6 = s.COV_EXT_NBR_6 ,
                         COV_EXT_REF_1 = s.COV_EXT_REF_1 ,
                         COV_EXT_REF_2 = s.COV_EXT_REF_2 ,
                         COV_NARTVE = s.COV_NARTVE ,
                         NJ_SURPLUS = s.NJ_SURPLUS ,
                         AUDITABLE = s.AUDITABLE ,
                         ADMITTED = s.ADMITTED ,
                         EXEMPT = s.EXEMPT ,
                         SUBPROD_COMMISSION_PCT = s.SUBPROD_COMMISSION_PCT ,
                         PLCY_CD = s.PLCY_CD
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         COV_CD ,
                         MSTR_PLCY_CD ,
                         COV_ENDRSMT_NUM ,
                         COV_TYPE ,
                         COV_CAT ,
                         COV_START_DT ,
                         COV_END_DT ,
                         COV_LIMIT_AMT ,
                         COV_DED1 ,
                         COV_DED2 ,
                         COV_PREM ,
                         COV_ORIG_CURR ,
                         DED1_CURR ,
                         DED2_CURR ,
                         COV_LIMIT_USD ,
                         COV_DED1_USD ,
                         COV_DED2_USD ,
                         COV_PREM_USD ,
                         COV_PREM_RT ,
                         COV_EXCH_RT ,
                         COV_RTNG_BASIS_AMT ,
                         COV_FLG_1 ,
                         COV_FLG_2 ,
                         COV_FLG_3 ,
                         COV_NBR_1 ,
                         COV_EXT_CD_1 ,
                         COV_EXT_CD_2 ,
                         COV_EXT_DT_1 ,
                         COV_EXT_DT_2 ,
                         COV_EXT_DT_3 ,
                         COV_EXT_DT_4 ,
                         COV_EXT_NBR_1 ,
                         COV_EXT_NBR_2 ,
                         COV_EXT_NBR_3 ,
                         COV_EXT_NBR_4 ,
                         COV_EXT_NBR_5 ,
                         COV_EXT_NBR_6 ,
                         COV_EXT_REF_1 ,
                         COV_EXT_REF_2 ,
                         COV_NARTVE ,
                         NJ_SURPLUS ,
                         AUDITABLE ,
                         ADMITTED ,
                         EXEMPT ,
                         SUBPROD_COMMISSION_PCT ,
                         PLCY_CD
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.COV_CD ,
                         s.MSTR_PLCY_CD ,
                         s.COV_ENDRSMT_NUM ,
                         s.COV_TYPE ,
                         s.COV_CAT ,
                         s.COV_START_DT ,
                         s.COV_END_DT ,
                         s.COV_LIMIT_AMT ,
                         s.COV_DED1 ,
                         s.COV_DED2 ,
                         s.COV_PREM ,
                         s.COV_ORIG_CURR ,
                         s.DED1_CURR ,
                         s.DED2_CURR ,
                         s.COV_LIMIT_USD ,
                         s.COV_DED1_USD ,
                         s.COV_DED2_USD ,
                         s.COV_PREM_USD ,
                         s.COV_PREM_RT ,
                         s.COV_EXCH_RT ,
                         s.COV_RTNG_BASIS_AMT ,
                         s.COV_FLG_1 ,
                         s.COV_FLG_2 ,
                         s.COV_FLG_3 ,
                         s.COV_NBR_1 ,
                         s.COV_EXT_CD_1 ,
                         s.COV_EXT_CD_2 ,
                         s.COV_EXT_DT_1 ,
                         s.COV_EXT_DT_2 ,
                         s.COV_EXT_DT_3 ,
                         s.COV_EXT_DT_4 ,
                         s.COV_EXT_NBR_1 ,
                         s.COV_EXT_NBR_2 ,
                         s.COV_EXT_NBR_3 ,
                         s.COV_EXT_NBR_4 ,
                         s.COV_EXT_NBR_5 ,
                         s.COV_EXT_NBR_6 ,
                         s.COV_EXT_REF_1 ,
                         s.COV_EXT_REF_2 ,
                         s.COV_NARTVE ,
                         s.NJ_SURPLUS ,
                         s.AUDITABLE ,
                         s.ADMITTED ,
                         s.EXEMPT ,
                         s.SUBPROD_COMMISSION_PCT ,
                         s.PLCY_CD
                       );
				

          
        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/

		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading ATT_COV_EDW table failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
