-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm301


--exec aw_Src.premium_singapore.usp_load_uwm301

CREATE PROCEDURE premium_singapore.usp_load_uwm301

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm301
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  16/05/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 2276. INC0284831, CCB #6875.
  **    30/06/2016  Robert Mc Gonigle  Revised MERGE.
  **                                   When a new set of records (defined by the
  **                                   uwm100 key) is available, replace the old
  **                                   set (defined by the same key value) entirely.
  **                                   This ensures no old records get left behind.
  **                                   AccuRev 2440. INC0292800, CCB #7091.		
  **    08/09/2016  Robert Mc Gonigle  Revised delete code to handle 'unreleased'
  **                                   policies.
  **                                   AccuRev 2746. INC0309586, CCB #7434.  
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
    DECLARE @RowsDeleted INT
    DECLARE @RowsInserted INT
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm301_merge_output'))  
      DROP TABLE ##temp_uwm301_merge_output
    
    CREATE TABLE ##temp_uwm301_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    [actprm] numeric(17,2) NULL,
    [act_ae] bit NULL,
    [body] varchar(30) NULL,
    [cert] varchar(16) NULL,
    [cha_no] varchar(50) NULL,
    [covcod] varchar(2) NULL,
    [driage] varchar(100) NULL,
    [dridip] varchar(60) NULL,
    [driexp] varchar(100) NULL,
    [drinam] varchar(100) NULL,    --[drinam] varchar(720),
    [endcnt] int NULL,
    [engine] int NULL,
    [eng_no] varchar(40) NULL,
    [itemno] int NULL,
    [logbok] varchar(16) NULL,
    [marsts] varchar(40) NULL,
    [modcod] varchar(8) NULL,
    [moddes] varchar(80) NULL,
    [ncbper] numeric(17,2) NULL,
    [ncbyrs] int NULL,
    [policy] varchar(32) NULL,
    [rencnt] int NULL,
    [riskgp] int NULL,
    [riskno] int NULL,
    [seats] int NULL,
    [sex] varchar(40) NULL,
    [tariff] varchar(2) NULL,
    [tons] numeric(17,2) NULL,
    [tpprm] numeric(17,2) NULL,
    [tp_ae] bit NULL,
    [trareg] varchar(20) NULL,
    [vehgrp] varchar(2) NULL,
    [vehreg] varchar(26) NULL,
    [vehuse] varchar(4) NULL,
    [yrmanu] int NULL,
    [upddat] date NULL,
    [sg_cod] varchar(4) NULL,
    [colour] varchar(30) NULL,
    [cocae] bit NULL,
    [cocno] int NULL,
    [reg_yr] int NULL,
    [flt_disc] numeric(17,2) NULL,
    [dem_disc] numeric(15,0) NULL,
    [ncb_pd] numeric(15,0) NULL,
    [finint] varchar(100) NULL,
    [biz_pd] numeric(17,2) NULL,
    [ext_ben] varchar(100) NULL,    --[ext_ben] varchar(max),
    [dpdper] numeric(17,2) NULL,
    [coeper] numeric(17,2) NULL,
    [makeid] numeric(15,0) NULL,
    [modelid] numeric(15,0) NULL,
    [makedes] varchar(100) NULL,    --[makedes] varchar(300),
    [cert_p] bit NULL,
    [ltadat] date NULL,
    [vehcom] date NULL,
    [vehexp] date NULL,
    [makecd] varchar(6) NULL,
    [claim1] numeric(17,2) NULL,
    [claim2] numeric(17,2) NULL,
    [claim3] numeric(17,2) NULL,
    [yrregn] int NULL,
    [retncb] bit NULL,
    [acno] varchar(14) NULL,
    [vehdwn] bit NULL,
    [dwlvreg] bit NULL,
    [icno] varchar(40) NULL,
    [clmhis] bit NULL,
    [ylobt] varchar(100) NULL,
    [occupn] varchar(100) NULL,    --[occupn] varchar(680),
    [birth] varchar(220) NULL,
    [cn_p] bit NULL,
    [targetp] numeric(17,2) NULL,
    [ltadat2] date NULL,
    [upddat2] date NULL,
    [wkspld] numeric(20,5) NULL,
    [disld%] varchar(140) NULL,
    [disld$] varchar(266) NULL,
    [Dlvar] varchar(100) NULL,    --[Dlvar] varchar(714),
    [driicn] varchar(100) NULL,    --[driicn] varchar(420),
    [cert2] varchar(2) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

        --
        -- Before merging aw_stg data into aw_src, mark the deleted_flag and dates to match
        -- the parent record in uwm100.
        --
        UPDATE target
        SET target.deleted_flag = u100.deleted_flag
        , target.modify_datetime = u100.modify_datetime
        , target.end_datetime = u100.end_datetime
        FROM aw_src.premium_singapore.uwm301 target
        JOIN aw_src.premium_singapore.uwm100 u100
        ON target.policy = u100.policy
        AND target.rencnt = u100.rencnt
        AND target.endcnt = u100.endcnt
        WHERE u100.deleted_flag IS NOT NULL
        AND ISNULL(target.deleted_flag, 0) != u100.deleted_flag
        
        SELECT @RowsDeleted = @@ROWCOUNT
        
			   MERGE aw_src.premium_singapore.uwm301 target
            USING 
            ( SELECT DISTINCT actprm, act_ae, body, cert, cha_no, covcod, driage, dridip, driexp, drinam, endcnt, engine, eng_no, itemno, logbok, marsts
              , modcod, moddes, ncbper, ncbyrs, REPLACE(policy, ' ', '') AS policy, rencnt, riskgp, riskno, seats, sex, tariff, tons, tpprm, tp_ae, trareg, vehgrp, vehreg
              , vehuse, yrmanu, upddat, sg_cod, colour, cocae, cocno, reg_yr, flt_disc, dem_disc, ncb_pd, finint, biz_pd, ext_ben, dpdper, coeper
              , makeid, modelid, makedes, cert_p, ltadat, vehcom, vehexp, makecd, claim1, claim2, claim3, yrregn, retncb, acno, vehdwn, dwlvreg
              , icno, clmhis, ylobt, occupn, birth, cn_p, targetp, ltadat2, upddat2, wkspld, [disld%], [disld$], Dlvar, driicn, cert2
              FROM aw_stg.premium_singapore.uwm301_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt )

            WHEN MATCHED
              THEN DELETE

            OUTPUT $Action Action_Out, src.actprm, src.act_ae, src.body, src.cert, src.cha_no, src.covcod, src.driage, src.dridip, src.driexp, src.drinam, src.endcnt, src.engine, src.eng_no, src.itemno, src.logbok, src.marsts
            , src.modcod, src.moddes, src.ncbper, src.ncbyrs, src.policy, src.rencnt, src.riskgp, src.riskno, src.seats, src.sex, src.tariff, src.tons, src.tpprm, src.tp_ae, src.trareg, src.vehgrp, src.vehreg
            , src.vehuse, src.yrmanu, src.upddat, src.sg_cod, src.colour, src.cocae, src.cocno, src.reg_yr, src.flt_disc, src.dem_disc, src.ncb_pd, src.finint, src.biz_pd, src.ext_ben, src.dpdper, src.coeper
            , src.makeid, src.modelid, src.makedes, src.cert_p, src.ltadat, src.vehcom, src.vehexp, src.makecd, src.claim1, src.claim2, src.claim3, src.yrregn, src.retncb, src.acno, src.vehdwn, src.dwlvreg
            , src.icno, src.clmhis, src.ylobt, src.occupn, src.birth, src.cn_p, src.targetp, src.ltadat2, src.upddat2, src.wkspld, src.[disld%], src.[disld$], src.Dlvar, src.driicn, src.cert2
            INTO ##temp_uwm301_merge_output;

            INSERT INTO aw_src.premium_singapore.uwm301 ( actprm, act_ae, body, cert, cha_no, covcod, driage, dridip, driexp, drinam, endcnt, engine, eng_no, itemno, logbok, marsts
              , modcod, moddes, ncbper, ncbyrs, policy, rencnt, riskgp, riskno, seats, sex, tariff, tons, tpprm, tp_ae, trareg, vehgrp, vehreg
              , vehuse, yrmanu, upddat, sg_cod, colour, cocae, cocno, reg_yr, flt_disc, dem_disc, ncb_pd, finint, biz_pd, ext_ben, dpdper, coeper
              , makeid, modelid, makedes, cert_p, ltadat, vehcom, vehexp, makecd, claim1, claim2, claim3, yrregn, retncb, acno, vehdwn, dwlvreg
              , icno, clmhis, ylobt, occupn, birth, cn_p, targetp, ltadat2, upddat2, wkspld, [disld%], [disld$], Dlvar, driicn, cert2
			        )
            SELECT src.actprm, src.act_ae, src.body, src.cert, src.cha_no, src.covcod, src.driage, src.dridip, src.driexp, src.drinam, src.endcnt, src.engine, src.eng_no, src.itemno, src.logbok, src.marsts
              , src.modcod, src.moddes, src.ncbper, src.ncbyrs, REPLACE(src.policy, ' ', '') AS policy, src.rencnt, src.riskgp, src.riskno, src.seats, src.sex, src.tariff, src.tons, src.tpprm, src.tp_ae, src.trareg, src.vehgrp, src.vehreg
              , src.vehuse, src.yrmanu, src.upddat, src.sg_cod, src.colour, src.cocae, src.cocno, src.reg_yr, src.flt_disc, src.dem_disc, src.ncb_pd, src.finint, src.biz_pd, src.ext_ben, src.dpdper, src.coeper
              , src.makeid, src.modelid, src.makedes, src.cert_p, src.ltadat, src.vehcom, src.vehexp, src.makecd, src.claim1, src.claim2, src.claim3, src.yrregn, src.retncb, src.acno, src.vehdwn, src.dwlvreg
              , src.icno, src.clmhis, src.ylobt, src.occupn, src.birth, src.cn_p, src.targetp, src.ltadat2, src.upddat2, src.wkspld, src.[disld%], src.[disld$], src.Dlvar, src.driicn, src.cert2
            FROM aw_stg.premium_singapore.uwm301_Latest src

        /*Gather info for etl_controller*/
        SELECT @RowsInserted = @@ROWCOUNT
        SELECT @RowsDeleted = @RowsDeleted + COUNT(*) FROM ##temp_uwm301_merge_output WHERE MergeAction = 'DELETE'
        SELECT @RowsInserted = @RowsInserted + COUNT(*) FROM ##temp_uwm301_merge_output WHERE MergeAction = 'INSERT'
        SELECT @DeleteString = 'Rows deleted: ' + CAST(@RowsDeleted AS VARCHAR) + ', '
        SELECT @InsertString = 'Rows inserted: ' +  CAST(@RowsInserted AS VARCHAR) + ', '
        SELECT @UpdateString = 'Rows updated: ' +  CAST(COUNT(*) AS VARCHAR) + '.'
        FROM ##temp_uwm301_merge_output WHERE MergeAction = 'UPDATE'
                
        SELECT @vn_rows_processed = COUNT(*) FROM ##temp_uwm301_merge_output        
        SET @etlControllerComment = @DeleteString + @InsertString + @UpdateString       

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
            @pn_error_number = @vn_error, @ps_comment = @etlControllerComment,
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
                      
