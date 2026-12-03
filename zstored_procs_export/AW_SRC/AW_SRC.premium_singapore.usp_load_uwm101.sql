-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_uwm101


--exec aw_Src.premium_singapore.usp_load_uwm101

CREATE PROCEDURE premium_singapore.usp_load_uwm101

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_uwm101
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


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm101_merge_output'))  
      DROP TABLE ##temp_uwm101_merge_output
    
    CREATE TABLE ##temp_uwm101_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    com1_g numeric(17,2) NULL,
com1_i numeric(17,2) NULL,
com2_i numeric(17,2) NULL,
com3_g numeric(17,2) NULL,
com3_i numeric(17,2) NULL,
com4_g numeric(17,2) NULL,
com4_i numeric(17,2) NULL,
desc_i varchar(68) NULL,
docno2 varchar(14) NULL,
docno3 varchar(14) NULL,
docnoi varchar(14) NULL,
duedat date NULL,
endcnt int NULL,
gstae bit NULL,
instno int NULL,
pfee_i numeric(17,2) NULL,
policy varchar(32) NULL,
prem_g numeric(17,2) NULL,
prem_i numeric(17,2) NULL,
pstp_i numeric(17,2) NULL,
ptax_i numeric(17,2) NULL,
rencnt int NULL,
rfee_i numeric(17,2) NULL,
rstp_i numeric(17,2) NULL,
rtax_i numeric(17,2) NULL,
trty1i varchar(2) NULL,
trty2i varchar(2) NULL,
trty3i varchar(2) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_singapore.uwm101 target
            USING 
            ( SELECT com1_g, com1_i, com2_i, com3_g, com3_i, com4_g, com4_i, desc_i, docno2, docno3, docnoi, duedat, endcnt, gstae, instno, pfee_i, REPLACE(policy, ' ', '') AS policy, prem_g, prem_i, pstp_i, ptax_i, rencnt, rfee_i, rstp_i, rtax_i, trty1i, trty2i, trty3i
              FROM aw_stg.premium_singapore.uwm101_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt AND target.instno = src.instno)
            WHEN NOT MATCHED 
              THEN INSERT ( com1_g, com1_i, com2_i, com3_g, com3_i, com4_g, com4_i, desc_i, docno2, docno3, docnoi, duedat, endcnt, gstae, instno, pfee_i, policy, prem_g, prem_i, pstp_i, ptax_i, rencnt, rfee_i, rstp_i, rtax_i, trty1i, trty2i, trty3i
			        )
             VALUES ( src.com1_g, src.com1_i, src.com2_i, src.com3_g, src.com3_i, src.com4_g, src.com4_i, src.desc_i, src.docno2, src.docno3, src.docnoi, src.duedat, src.endcnt, src.gstae, src.instno, src.pfee_i, src.policy, src.prem_g, src.prem_i, src.pstp_i, src.ptax_i, src.rencnt, src.rfee_i, src.rstp_i, src.rtax_i, src.trty1i, src.trty2i, src.trty3i
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.com1_g = src.com1_g,
target.com1_i = src.com1_i,
target.com2_i = src.com2_i,
target.com3_g = src.com3_g,
target.com3_i = src.com3_i,
target.com4_g = src.com4_g,
target.com4_i = src.com4_i,
target.desc_i = src.desc_i,
target.docno2 = src.docno2,
target.docno3 = src.docno3,
target.docnoi = src.docnoi,
target.duedat = src.duedat,
target.endcnt = src.endcnt,
target.gstae = src.gstae,
target.instno = src.instno,
target.pfee_i = src.pfee_i,
target.policy = src.policy,
target.prem_g = src.prem_g,
target.prem_i = src.prem_i,
target.pstp_i = src.pstp_i,
target.ptax_i = src.ptax_i,
target.rencnt = src.rencnt,
target.rfee_i = src.rfee_i,
target.rstp_i = src.rstp_i,
target.rtax_i = src.rtax_i,
target.trty1i = src.trty1i,
target.trty2i = src.trty2i,
target.trty3i = src.trty3i

            OUTPUT $Action Action_Out, src.com1_g, src.com1_i, src.com2_i, src.com3_g, src.com3_i, src.com4_g, src.com4_i, src.desc_i, src.docno2, src.docno3, src.docnoi, src.duedat, src.endcnt, src.gstae, src.instno, src.pfee_i, src.policy, src.prem_g, src.prem_i, src.pstp_i, src.ptax_i, src.rencnt, src.rfee_i, src.rstp_i, src.rtax_i, src.trty1i, src.trty2i, src.trty3i
            INTO ##temp_uwm101_merge_output;
 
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
                      
