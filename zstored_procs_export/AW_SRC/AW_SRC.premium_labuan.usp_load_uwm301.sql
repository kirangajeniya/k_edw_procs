-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_uwm301


--exec aw_Src.premium_labuan.usp_load_uwm301

CREATE PROCEDURE premium_labuan.usp_load_uwm301

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_uwm301
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  16/05/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2276. INC0284831, CCB #6875.
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    DECLARE @DeleteString VARCHAR(100)
    DECLARE @InsertString VARCHAR(100)
    DECLARE @UpdateString VARCHAR(100)
    DECLARE @etlControllerComment VARCHAR(255)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY
  
      BEGIN TRANSACTION 

        DECLARE @stgRowCount INT = 0
        SELECT @stgRowCount = COUNT(*) FROM aw_stg.premium_labuan.uwm301_Latest
        IF (@stgRowCount > 0)--don't truncate aw_src if aw_stg is empty - maybe the load failed
        BEGIN
        
          TRUNCATE TABLE aw_src.premium_labuan.uwm301
        
          INSERT INTO aw_src.premium_labuan.uwm301 (actprm, act_ae, body, cert, cha_no, covcod, driage, dridip, driexp, drinam, endcnt, engine, eng_no, itemno, logbok, marsts
              , modcod, moddes, ncbper, ncbyrs, policy, rencnt, riskgp, riskno, seats, sex, tariff, tons, tpprm, tp_ae, trareg, vehgrp, vehreg
              , vehuse, yrmanu, upddat, sg_cod, colour, cocae, cocno, reg_yr, flt_disc, dem_disc, ncb_pd, finint, biz_pd, ext_ben, dpdper, coeper
              , makeid, modelid, makedes, cert_p, ltadat, vehcom, vehexp, makecd, claim1, claim2, claim3, yrregn, retncb, acno, vehdwn, dwlvreg
              , icno, clmhis, ylobt, occupn, birth, cn_p, targetp, ltadat2, upddat2, wkspld, [disld%], [disld$], Dlvar, driicn, cert2)
          SELECT actprm, act_ae, body, cert, cha_no, covcod, driage, dridip, driexp, drinam, endcnt, engine, eng_no, itemno, logbok, marsts
              , modcod, moddes, ncbper, ncbyrs, REPLACE(policy, ' ', '') AS policy, rencnt, riskgp, riskno, seats, sex, tariff, tons, tpprm, tp_ae, trareg, vehgrp, vehreg
              , vehuse, yrmanu, upddat, sg_cod, colour, cocae, cocno, reg_yr, flt_disc, dem_disc, ncb_pd, finint, biz_pd, ext_ben, dpdper, coeper
              , makeid, modelid, makedes, cert_p, ltadat, vehcom, vehexp, makecd, claim1, claim2, claim3, yrregn, retncb, acno, vehdwn, dwlvreg
              , icno, clmhis, ylobt, occupn, birth, cn_p, targetp, ltadat2, upddat2, wkspld, [disld%], [disld$], Dlvar, driicn, cert2 
          FROM aw_stg.premium_labuan.uwm301_Latest
        END
        
 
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
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      
