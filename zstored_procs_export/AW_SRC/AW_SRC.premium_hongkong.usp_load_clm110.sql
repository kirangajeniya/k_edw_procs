-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_clm110


--exec aw_Src.premium_hongkong.usp_load_clm110

CREATE PROCEDURE premium_hongkong.usp_load_clm110

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_clm110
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_clm110_merge_output'))  
      DROP TABLE ##temp_clm110_merge_output
    
    CREATE TABLE ##temp_clm110_merge_output (
      MergeAction           VARCHAR (10)   NULL,
    adresee varchar(28) NULL,
bptr01 int NULL,
caddr1 varchar(140) NULL,
caddr2 varchar(140) NULL,
caddr3 varchar(140) NULL,
caddr4 varchar(80) NULL,
claim varchar(48) NULL,
clmant int NULL,
clmdat date NULL,
clmveh varchar(60) NULL,
clname varchar(200) NULL,
clstat varchar(4) NULL,
costrpr numeric(15,0) NULL,
driage1 int NULL,
driage2 int NULL,
drinam1 varchar(120) NULL,
drinam2 varchar(120) NULL,
driver varchar(200) NULL,
elprted bit NULL,
email varchar(160) NULL,
excess numeric(15,0) NULL,
fname varchar(140) NULL,
fptr01 int NULL,
icno varchar(60) NULL,
location varchar(200) NULL,
ntitle varchar(60) NULL,
oldic varchar(60) NULL,
postcd varchar(32) NULL,
prteql bit NULL,
sg_cod varchar(8) NULL,
stcaus varchar(4) NULL,
styp20 varchar(320) NULL,
sval20 varchar(320) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.clm110 target
            USING 
            ( SELECT DISTINCT adresee, bptr01, caddr1, caddr2, caddr3, caddr4, claim, clmant, clmdat, clmveh, clname, clstat, costrpr, driage1, driage2, drinam1, drinam2, driver, elprted, email, excess, fname, fptr01, icno, location, ntitle, oldic, postcd, prteql, sg_cod, stcaus, styp20, sval20
              FROM aw_stg.premium_hongkong.clm110_Latest
            ) src
            ON ( target.claim = src.claim AND target.clmant = src.clmant)
            WHEN NOT MATCHED 
              THEN INSERT ( adresee, bptr01, caddr1, caddr2, caddr3, caddr4, claim, clmant, clmdat, clmveh, clname, clstat, costrpr, driage1, driage2, drinam1, drinam2, driver, elprted, email, excess, fname, fptr01, icno, location, ntitle, oldic, postcd, prteql, sg_cod, stcaus, styp20, sval20
			        )
             VALUES ( src.adresee, src.bptr01, src.caddr1, src.caddr2, src.caddr3, src.caddr4, src.claim, src.clmant, src.clmdat, src.clmveh, src.clname, src.clstat, src.costrpr, src.driage1, src.driage2, src.drinam1, src.drinam2, src.driver, src.elprted, src.email, src.excess, src.fname, src.fptr01, src.icno, src.location, src.ntitle, src.oldic, src.postcd, src.prteql, src.sg_cod, src.stcaus, src.styp20, src.sval20
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.adresee = src.adresee,
target.bptr01 = src.bptr01,
target.caddr1 = src.caddr1,
target.caddr2 = src.caddr2,
target.caddr3 = src.caddr3,
target.caddr4 = src.caddr4,
target.claim = src.claim,
target.clmant = src.clmant,
target.clmdat = src.clmdat,
target.clmveh = src.clmveh,
target.clname = src.clname,
target.clstat = src.clstat,
target.costrpr = src.costrpr,
target.driage1 = src.driage1,
target.driage2 = src.driage2,
target.drinam1 = src.drinam1,
target.drinam2 = src.drinam2,
target.driver = src.driver,
target.elprted = src.elprted,
target.email = src.email,
target.excess = src.excess,
target.fname = src.fname,
target.fptr01 = src.fptr01,
target.icno = src.icno,
target.location = src.location,
target.ntitle = src.ntitle,
target.oldic = src.oldic,
target.postcd = src.postcd,
target.prteql = src.prteql,
target.sg_cod = src.sg_cod,
target.stcaus = src.stcaus,
target.styp20 = src.styp20,
target.sval20 = src.sval20

            OUTPUT $Action Action_Out, src.adresee, src.bptr01, src.caddr1, src.caddr2, src.caddr3, src.caddr4, src.claim, src.clmant, src.clmdat, src.clmveh, src.clname, src.clstat, src.costrpr, src.driage1, src.driage2, src.drinam1, src.drinam2, src.driver, src.elprted, src.email, src.excess, src.fname, src.fptr01, src.icno, src.location, src.ntitle, src.oldic, src.postcd, src.prteql, src.sg_cod, src.stcaus, src.styp20, src.sval20
            INTO ##temp_clm110_merge_output;
 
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
                      
