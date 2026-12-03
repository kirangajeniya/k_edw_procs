-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_ihm130


--exec aw_Src.premium_singapore.usp_load_ihm130

CREATE PROCEDURE premium_singapore.usp_load_ihm130

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_ihm130
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  01/12/2016  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev 1821. INC0252212, CCB #5984.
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
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_ihm130_merge_output'))  
      DROP TABLE ##temp_ihm130_merge_output
    
    CREATE TABLE ##temp_ihm130_merge_output (
      MergeAction           VARCHAR (10)   NULL,    
      trnty1 varchar(2),
      docno varchar(14),
      branch varchar(4),
      syid varchar(4),
      claim varchar(24),
      clmant int,
      clitem int,
      cpc_cd varchar(6),
      trndat date,
      curcod varchar(6),
      net_d numeric(17,2),
      netl_d numeric(17,2),
      netr_d numeric(17,2),
      cur_b varchar(6),
      bamt numeric(17,2),
      bamtl numeric(17,2),
      bamtr numeric(17,2),
      entid varchar(12),
      entdat date,
      enttim varchar(16),
      patycd varchar(4),
      paydet varchar(70),
      paid numeric(17,2),
      relid varchar(24),
      reldat date,
      limcod varchar(4),
      hdlimf numeric(15,0),
      hdlimt numeric(15,0),
      salimf numeric(15,0),
      salimt numeric(15,0),
      soid varchar(12),
      sodat date,
      sotim varchar(16)       
    )
	  
    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.premium_singapore.ihm130 target
            USING 
            ( SELECT trnty1, docno, branch, syid, claim, clmant, clitem, cpc_cd, trndat,
                     curcod, net_d, netl_d, netr_d, cur_b, bamt, bamtl, bamtr, entid,
                     entdat, enttim, patycd, paydet, paid, relid, reldat, limcod, hdlimf,
                     hdlimt, salimf, salimt, soid, sodat, sotim
              FROM aw_stg.premium_singapore.ihm130_Latest
            ) src
            ON ( target.trnty1 = src.trnty1 AND target.docno = src.docno
			 AND target.branch = src.branch AND target.syid = src.syid
			 AND target.claim = src.claim AND target.clmant = src.clmant
			 AND target.clitem = src.clitem AND target.cpc_cd = src.cpc_cd)
										   
            WHEN NOT MATCHED 
              THEN INSERT ( trnty1, docno, branch, syid, claim, clmant, clitem, cpc_cd, trndat,
                            curcod, net_d, netl_d, netr_d, cur_b, bamt, bamtl, bamtr, entid,
                            entdat, enttim, patycd, paydet, paid, relid, reldat, limcod, hdlimf,
                            hdlimt, salimf, salimt, soid, sodat, sotim
			        )
             VALUES ( src.trnty1, src.docno, src.branch, src.syid, src.claim, src.clmant, src.clitem, src.cpc_cd, src.trndat,
                      src.curcod, src.net_d, src.netl_d, src.netr_d, src.cur_b, src.bamt, src.bamtl, src.bamtr, src.entid,
                      src.entdat, src.enttim, src.patycd, src.paydet, src.paid, src.relid, src.reldat, src.limcod, src.hdlimf,
                      src.hdlimt, src.salimf, src.salimt, src.soid, src.sodat, src.sotim
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.trnty1 = src.trnty1,
                target.docno = src.docno,
                target.branch = src.branch,
                target.syid   = src.syid,
                target.claim  = src.claim,
                target.clmant = src.clmant,
                target.clitem = src.clitem,
                target.cpc_cd = src.cpc_cd,
                target.trndat = src.trndat,
                target.curcod = src.curcod,
                target.net_d  = src.net_d,
                target.netl_d = src.netl_d,
                target.netr_d = src.netr_d,
                target.cur_b  = src.cur_b,
                target.bamt   = src.bamt,
                target.bamtl  = src. bamtl,
                target.bamtr  = src.bamtr,
                target.entid  = src.entid,
                target.entdat = src.entdat,
                target.enttim = src.enttim,
                target.patycd = src.patycd,
                target.paydet = src.paydet,
                target.paid   = src.paid,
                target.relid  = src.relid,
                target.reldat = src.reldat,
                target.limcod = src.limcod,
                target.hdlimf = src.hdlimf,
                target.hdlimt = src.hdlimt,
                target.salimf = src.salimf,
                target.salimt = src.salimt,
                target.soid   = src.soid,
                target.sodat  = src.sodat,
                target.sotim  = src.sotim

            OUTPUT $Action Action_Out, src.trnty1, src.docno, src.branch, src.syid, src.claim, src.clmant, src.clitem, src.cpc_cd, src.trndat,
                   src.curcod, src.net_d, src.netl_d, src.netr_d, src.cur_b, src.bamt, src.bamtl, src.bamtr, src.entid,
                   src.entdat, src.enttim, src.patycd, src.paydet, src.paid, src.relid, src.reldat, src.limcod, src.hdlimf,
                   src.hdlimt, src.salimf, src.salimt, src.soid, src.sodat, src.sotim
            INTO ##temp_ihm130_merge_output;
 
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
                      
