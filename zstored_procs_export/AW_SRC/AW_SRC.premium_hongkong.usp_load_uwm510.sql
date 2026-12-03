-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm510


--exec aw_Src.premium_hongkong.usp_load_uwm510

CREATE PROCEDURE premium_hongkong.usp_load_uwm510

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm510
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_uwm510_merge_output'))  
      DROP TABLE ##temp_uwm510_merge_output
    
    CREATE TABLE ##temp_uwm510_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    bckdat date NULL,
breath varchar(40) NULL,
built int NULL,
crewno int NULL,
depth varchar(40) NULL,
dwt numeric(17,2) NULL,
engmak varchar(16) NULL,
engmod varchar(16) NULL,
engno varchar(68) NULL,
flag_c varchar(8) NULL,
grt numeric(17,2) NULL,
horse int NULL,
length varchar(40) NULL,
licenc varchar(40) NULL,
manuf varchar(160) NULL,
mds int NULL,
nrt numeric(17,2) NULL,
syid varchar(8) NULL,
v_clas varchar(40) NULL,
vcncod varchar(16) NULL,
vesagt varchar(28) NULL,
vesdes varchar(180) NULL,
vesnam varchar(160) NULL,
vesnam2 varchar(160) NULL,
vesno varchar(24) NULL,
vesown varchar(28) NULL,
vestyc varchar(8) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.uwm510 target
            USING 
            ( SELECT bckdat, breath, built, crewno, depth, dwt, engmak, engmod, engno, flag_c, grt, horse, length, licenc, manuf, mds, nrt, syid, v_clas, vcncod, vesagt, vesdes, vesnam, vesnam2, vesno, vesown, vestyc
              FROM aw_stg.premium_hongkong.uwm510_Latest
            ) src
            ON ( target.vesno = src.vesno)
            WHEN NOT MATCHED 
              THEN INSERT ( bckdat, breath, built, crewno, depth, dwt, engmak, engmod, engno, flag_c, grt, horse, length, licenc, manuf, mds, nrt, syid, v_clas, vcncod, vesagt, vesdes, vesnam, vesnam2, vesno, vesown, vestyc
			        )
             VALUES ( src.bckdat, src.breath, src.built, src.crewno, src.depth, src.dwt, src.engmak, src.engmod, src.engno, src.flag_c, src.grt, src.horse, src.length, src.licenc, src.manuf, src.mds, src.nrt, src.syid, src.v_clas, src.vcncod, src.vesagt, src.vesdes, src.vesnam, src.vesnam2, src.vesno, src.vesown, src.vestyc
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.bckdat = src.bckdat,
target.breath = src.breath,
target.built = src.built,
target.crewno = src.crewno,
target.depth = src.depth,
target.dwt = src.dwt,
target.engmak = src.engmak,
target.engmod = src.engmod,
target.engno = src.engno,
target.flag_c = src.flag_c,
target.grt = src.grt,
target.horse = src.horse,
target.length = src.length,
target.licenc = src.licenc,
target.manuf = src.manuf,
target.mds = src.mds,
target.nrt = src.nrt,
target.syid = src.syid,
target.v_clas = src.v_clas,
target.vcncod = src.vcncod,
target.vesagt = src.vesagt,
target.vesdes = src.vesdes,
target.vesnam = src.vesnam,
target.vesnam2 = src.vesnam2,
target.vesno = src.vesno,
target.vesown = src.vesown,
target.vestyc = src.vestyc

            OUTPUT $Action Action_Out, src.bckdat, src.breath, src.built, src.crewno, src.depth, src.dwt, src.engmak, src.engmod, src.engno, src.flag_c, src.grt, src.horse, src.length, src.licenc, src.manuf, src.mds, src.nrt, src.syid, src.v_clas, src.vcncod, src.vesagt, src.vesdes, src.vesnam, src.vesnam2, src.vesno, src.vesown, src.vestyc
            INTO ##temp_uwm510_merge_output;
 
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
                      
