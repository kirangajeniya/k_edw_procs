-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_load_clm140


--exec aw_Src.premium_singapore.usp_load_clm140

CREATE PROCEDURE premium_singapore.usp_load_clm140

AS 

	/*****************************************************************************
	**		Name:	premium_singapore.usp_load_clm140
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

/*
	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm140_merge_output'))  
      DROP TABLE ##temp_clm140_merge_output
    
    CREATE TABLE ##temp_clm140_merge_output (
      MergeAction           VARCHAR (10)   NULL,
      agtnam varchar(100) NULL,
      agtref varchar(100) NULL,
      claim varchar(24) NULL,
      entdat date NULL,
      insref varchar(14) NULL,
      lastremd date NULL,
      loddat date NULL,
      Name varchar(100) NULL,
      recamt numeric(17,2) NULL,
      recamtl numeric(17,2) NULL,
      Recover numeric(17,2) NULL,
      recover_r numeric(17,2) NULL,
      Reminder date NULL,
      Set_date date NULL,
      sharef varchar(14) NULL,
      Sub_exp date NULL,
      Sub_stat varchar(2) NULL,
      typrec varchar(4) NULL,
      usrid varchar(12) NULL,
      vehref varchar(100) NULL
    )
*/
    BEGIN TRY
                                               
      BEGIN TRANSACTION 

        DECLARE @stgRowCount INT = 0
        SELECT @stgRowCount = COUNT(*) FROM aw_stg.premium_singapore.clm140_Latest
        IF (@stgRowCount > 0)--don't truncate aw_src if aw_stg is empty - maybe the load failed
        BEGIN
        
          TRUNCATE TABLE aw_src.premium_singapore.clm140
          
          INSERT INTO aw_src.premium_singapore.clm140 (agtnam, agtref, claim, entdat, insref, lastremd, loddat, Name, recamt, recamtl, Recover, recover_r
          , Reminder, Set_date, sharef, Sub_exp, Sub_stat, typrec, usrid, vehref)
          SELECT agtnam, agtref, claim, entdat, insref, lastremd, loddat, Name, recamt, recamtl, Recover, recover_r
          , Reminder, Set_date, sharef, Sub_exp, Sub_stat, typrec, usrid, vehref      
          FROM aw_stg.premium_singapore.clm140_Latest
      
        END
/*
			   MERGE aw_src.premium_singapore.clm140 target
            USING 
            ( SELECT DISTINCT agtnam, agtref, claim, entdat, insref, lastremd, loddat, Name, recamt, recamtl, Recover, recover_r
            , Reminder, Set_date, sharef, Sub_exp, Sub_stat, typrec, usrid, vehref
              FROM aw_stg.premium_singapore.clm140_Latest
            ) src
            ON ( target.claim = src.claim)
            WHEN NOT MATCHED 
              THEN INSERT ( agtnam, agtref, claim, entdat, insref, lastremd, loddat, Name, recamt, recamtl, Recover, recover_r
              , Reminder, Set_date, sharef, Sub_exp, Sub_stat, typrec, usrid, vehref
			        )
             VALUES ( src.agtnam, src.agtref, src.claim, src.entdat, src.insref, src.lastremd, src.loddat, src.Name
             , src.recamt, src.recamtl, src.Recover, src.recover_r, src.Reminder, src.Set_date, src.sharef, src.Sub_exp, src.Sub_stat
             , src.typrec, src.usrid, src.vehref
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.agtnam = src.agtnam,
                target.agtref = src.agtref,
                target.claim = src.claim,
                target.entdat = src.entdat,
                target.insref = src.insref,
                target.lastremd = src.lastremd,
                target.loddat = src.loddat,
                target.Name = src.Name,
                target.recamt = src.recamt,
                target.recamtl = src.recamtl,
                target.Recover = src.Recover,
                target.recover_r = src.recover_r,
                target.Reminder = src.Reminder,
                target.Set_date = src.Set_date,
                target.sharef = src.sharef,
                target.Sub_exp = src.Sub_exp,
                target.Sub_stat = src.Sub_stat,
                target.typrec = src.typrec,
                target.usrid = src.usrid,
                target.vehref = src.vehref

            WHEN NOT MATCHED BY SOURCE
              THEN DELETE
              
            OUTPUT $Action Action_Out, src.agtnam, src.agtref, src.claim, src.entdat, src.insref, src.lastremd, src.loddat, src.Name
            , src.recamt, src.recamtl, src.Recover, src.recover_r, src.Reminder, src.Set_date, src.sharef, src.Sub_exp, src.Sub_stat
            , src.typrec, src.usrid, src.vehref
            INTO ##temp_clm140_merge_output;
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
                      
