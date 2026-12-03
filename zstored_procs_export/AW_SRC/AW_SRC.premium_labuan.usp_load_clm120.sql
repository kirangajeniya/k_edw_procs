-- Database: AW_SRC
-- Schema: premium_labuan
-- Procedure: usp_load_clm120


--exec aw_Src.premium_labuan.usp_load_clm120

CREATE PROCEDURE premium_labuan.usp_load_clm120

AS 

	/*****************************************************************************
	**		Name:	premium_labuan.usp_load_clm120
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  10/22/2015  Robert Mc Gonigle  Initial creation.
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

/*
	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm120_merge_output'))  
      DROP TABLE ##temp_clm120_merge_output
    
    CREATE TABLE ##temp_clm120_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bencod varchar(8) NULL,
bptr01 bigint NULL,
claim varchar(24) NULL,
clitem int NULL,
clmant int NULL,
dloss1 varchar(70) NULL,
dloss2 varchar(70) NULL,
dloss3 varchar(70) NULL,
extcur varchar(6) NULL,
extest numeric(17,2) NULL,
extest_ori numeric(17,2) NULL,
extref varchar(14) NULL,
fptr01 bigint NULL,
intcur varchar(6) NULL,
intest numeric(17,2) NULL,
intest_ori numeric(17,2) NULL,
intref varchar(14) NULL,
itemno int NULL,
loss varchar(4) NULL,
loss2 varchar(4) NULL,
prdlos int NULL,
repcur varchar(6) NULL,
repest numeric(17,2) NULL,
repest_ori numeric(17,2) NULL,
repref varchar(14) NULL,
reptyp varchar(2) NULL,
si numeric(17,2) NULL,
soldat date NULL,
styp20 varchar(400) NULL,
sval20 varchar(400) NULL,
xsappl numeric(17,2) NULL,
xsappl_ori numeric(17,2) NULL,
xscurr varchar(6) NULL
    )
*/
    BEGIN TRY
  
      BEGIN TRANSACTION 
        TRUNCATE TABLE aw_src.premium_labuan.clm120
        INSERT INTO aw_src.premium_labuan.clm120 ( bencod, bptr01, claim, clitem, clmant, dloss1, dloss2, dloss3, extcur, extest, extest_ori, extref, fptr01, intcur, intest, intest_ori, intref, itemno, loss, loss2, prdlos, repcur, repest, repest_ori, repref, reptyp, si, soldat, styp20, sval20, xsappl, xsappl_ori, xscurr)
        SELECT bencod, bptr01, claim, clitem, clmant, dloss1, dloss2, dloss3, extcur, extest, extest_ori, extref, fptr01, intcur, intest, intest_ori, intref, itemno, loss, loss2, prdlos, repcur, repest, repest_ori, repref, reptyp, si, soldat, styp20, sval20, xsappl, xsappl_ori, xscurr
        FROM aw_stg.premium_labuan.clm120_Latest
/*
			   MERGE aw_src.premium_labuan.clm120 target
            USING 
            ( SELECT bencod, bptr01, claim, clitem, clmant, dloss1, dloss2, dloss3, extcur, extest, extest_ori, extref, fptr01, intcur, intest, intest_ori, intref, itemno, loss, loss2, prdlos, repcur, repest, repest_ori, repref, reptyp, si, soldat, styp20, sval20, xsappl, xsappl_ori, xscurr
              FROM aw_stg.premium_labuan.clm120_Latest
            ) src
            ON ( target.claim = src.claim AND target.clmant = src.clmant AND target.clitem = src.clitem)
            WHEN NOT MATCHED 
              THEN INSERT ( bencod, bptr01, claim, clitem, clmant, dloss1, dloss2, dloss3, extcur, extest, extest_ori, extref, fptr01, intcur, intest, intest_ori, intref, itemno, loss, loss2, prdlos, repcur, repest, repest_ori, repref, reptyp, si, soldat, styp20, sval20, xsappl, xsappl_ori, xscurr
			        )
             VALUES ( src.bencod, src.bptr01, src.claim, src.clitem, src.clmant, src.dloss1, src.dloss2, src.dloss3, src.extcur, src.extest, src.extest_ori, src.extref, src.fptr01, src.intcur, src.intest, src.intest_ori, src.intref, src.itemno, src.loss, src.loss2, src.prdlos, src.repcur, src.repest, src.repest_ori, src.repref, src.reptyp, src.si, src.soldat, src.styp20, src.sval20, src.xsappl, src.xsappl_ori, src.xscurr
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bencod = src.bencod,
target.bptr01 = src.bptr01,
target.claim = src.claim,
target.clitem = src.clitem,
target.clmant = src.clmant,
target.dloss1 = src.dloss1,
target.dloss2 = src.dloss2,
target.dloss3 = src.dloss3,
target.extcur = src.extcur,
target.extest = src.extest,
target.extest_ori = src.extest_ori,
target.extref = src.extref,
target.fptr01 = src.fptr01,
target.intcur = src.intcur,
target.intest = src.intest,
target.intest_ori = src.intest_ori,
target.intref = src.intref,
target.itemno = src.itemno,
target.loss = src.loss,
target.loss2 = src.loss2,
target.prdlos = src.prdlos,
target.repcur = src.repcur,
target.repest = src.repest,
target.repest_ori = src.repest_ori,
target.repref = src.repref,
target.reptyp = src.reptyp,
target.si = src.si,
target.soldat = src.soldat,
target.styp20 = src.styp20,
target.sval20 = src.sval20,
target.xsappl = src.xsappl,
target.xsappl_ori = src.xsappl_ori,
target.xscurr = src.xscurr

            OUTPUT $Action Action_Out, src.bencod, src.bptr01, src.claim, src.clitem, src.clmant, src.dloss1, src.dloss2, src.dloss3, src.extcur, src.extest, src.extest_ori, src.extref, src.fptr01, src.intcur, src.intest, src.intest_ori, src.intref, src.itemno, src.loss, src.loss2, src.prdlos, src.repcur, src.repest, src.repest_ori, src.repref, src.reptyp, src.si, src.soldat, src.styp20, src.sval20, src.xsappl, src.xsappl_ori, src.xscurr
            INTO ##temp_clm120_merge_output;
 */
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
                      
