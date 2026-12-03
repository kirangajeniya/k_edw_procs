-- Database: AW_SRC
-- Schema: premium_singapore
-- Procedure: usp_update_delta_rows


CREATE PROCEDURE [premium_singapore].[usp_update_delta_rows]
(
 @sourcetable VARCHAR(20) ,
 @extractdate VARCHAR(10)
)

AS 
    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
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

	BEGIN TRY
	
	BEGIN TRANSACTION

	DECLARE @filedate AS DATE
	SET @filedate =  CONVERT(date,@extractdate); 
	
	IF (@sourcetable = 'uwm')
	BEGIN
				--uwm100--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.uwm100_delta c
						INNER JOIN AW_SRC.premium_singapore.uwm100_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.uwm100_delta
				SET		archived = 1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--uwm120--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.uwm120_delta c
						INNER JOIN AW_SRC.premium_singapore.uwm120_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.uwm120_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;


				--uwm130--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.uwm130_delta c
						INNER JOIN AW_SRC.premium_singapore.uwm130_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
																		AND p.itemno = c.itemno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.uwm130_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--uwm200--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.uwm200_delta c
						INNER JOIN AW_SRC.premium_singapore.uwm200_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.csftq	 = c.csftq
																		AND p.rico = c.rico
																		AND p.c_enct = c.c_enct
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.uwm200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

				--uwd200--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.uwd200_delta c
						INNER JOIN AW_SRC.premium_singapore.uwd200_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.csftq	 = c.csftq
																		AND p.rico = c.rico
																		AND p.c_enct = c.c_enct
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.uwd200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
		
	END
		--claim tables--
		
	if (@sourcetable = 'clm')
	BEGIN
				--clm100--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm100_delta c
						INNER JOIN AW_SRC.premium_singapore.clm100_delta p ON c.claim = p.claim
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.clm100_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm110--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm110_delta c
						INNER JOIN AW_SRC.premium_singapore.clm110_delta p ON c.claim = p.claim
																	AND ISNULL(c.clmant,-1) = ISNULL(p.clmant,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.clm110_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm120--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm120_delta c
						INNER JOIN AW_SRC.premium_singapore.clm120_delta p ON c.claim = p.claim
																	and ISNULL(c.clmant,-1) = ISNULL(p.clmant,-1)
																	and ISNULL(c.clitem,-1) = ISNULL(p.clitem,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.clm120_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm130--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm130_delta c
						INNER JOIN AW_SRC.premium_singapore.clm130_delta p ON	p.claim = c.claim
																		AND ISNULL(p.clmant,-1) = ISNULL(c.clmant,0)
																		AND ISNULL(p.clitem,-1) = ISNULL(c.clitem,-1)
																		AND ISNULL(p.trnty1,'0') = ISNULL(c.trnty1,'0')
																		AND ISNULL(p.branch,'0') = ISNULL(c.branch,'0')
																		AND ISNULL(p.syid,'0') = ISNULL(c.syid,'0')
																		AND ISNULL(p.cpc_cd,0) = ISNULL(c.cpc_cd,0)
																		AND ISNULL(p.docno,0) = ISNULL(c.docno,0)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.clm130_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm131 (no updates done at source)
				UPDATE	AW_SRC.premium_singapore.clm131_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm301
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm301_delta c
						INNER JOIN AW_SRC.premium_singapore.clm301_delta p ON	p.claim = c.claim
																		AND ISNULL(p.clmant,-1) = ISNULL(c.clmant,-1)
																		AND ISNULL(p.clitem,-1) = ISNULL(c.clitem,-1)
																		AND ISNULL(p.cpc_cd,'0') = ISNULL(c.cpc_cd,'0')
																		AND ISNULL(p.orgtrn,'0000') = ISNULL(c.orgtrn,'0000')
																		AND ISNULL(p.orgdoc,'0') = ISNULL(c.orgdoc,'0')
																		AND ISNULL(p.trndoc,'0') = ISNULL(c.trndoc,'0')
																		AND ISNULL(p.csftq,'0') = ISNULL(c.csftq,'0')
																		AND ISNULL(p.rico,'0') = ISNULL(c.rico,'0')
																		AND ISNULL(p.currec,'000') = ISNULL(c.currec,'000')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_singapore.clm301_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm300
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm300_delta c
						INNER JOIN AW_SRC.premium_singapore.clm300_delta p ON p.claim = c.claim
																	AND ISNULL(p.csftq,'0') = ISNULL(c.csftq,'0')			
																	AND ISNULL(p.rico,'0') = ISNULL(c.rico,'0')					
																	AND ISNULL(p.vcount,-1) = ISNULL(c.vcount,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_singapore.clm300_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm200
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm200_delta c
						INNER JOIN AW_SRC.premium_singapore.clm200_delta p ON ISNULL(p.trnty1,'00') = ISNULL(c.trnty1,'00')
																	AND p.docno = c.docno
																	AND p.branch = c.branch
																	AND ISNULL(p.syid,'-1') = ISNULL(c.syid,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_singapore.clm200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm102
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_singapore.clm102_delta c
						INNER JOIN AW_SRC.premium_singapore.clm102_delta p ON p.claim =c.claim
																	AND p.stdat = c.stdat
																	AND p.entdat = c.entdat
																	AND ISNULL(p.enttim,'-1') = ISNULL(c.enttim,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_singapore.clm102_delta				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;
	END

	
	if (@sourcetable = 'deltafeedlog')
	BEGIN
			--initialize #postdeltarowcounts table
			SELECT cast('' as varchar(50)) as tablename,0 as totalrows into #postdeltarowcounts where 1=0 ;

			--populate rowscounts
			insert into #postdeltarowcounts (tablename, totalrows)
			select 'uwm100' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.uwm100_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm120' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.uwm120_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm130' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.uwm130_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm200' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.uwm200_delta with(nolock) where archived=0 UNION ALL 
			select 'uwd200' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.uwd200_delta with(nolock) where archived=0 UNION ALL 

			select 'clm100' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm100_delta with(nolock) where archived=0 UNION ALL 
			select 'clm110' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm110_delta with(nolock) where archived=0 UNION ALL 
			select 'clm120' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm120_delta with(nolock) where archived=0 UNION ALL 
			select 'clm200' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm200_delta with(nolock) where archived=0 UNION ALL 
			select 'clm130' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm130_delta with(nolock) where archived=0 UNION ALL 
			select 'clm131' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm131_delta with(nolock) where archived=0 UNION ALL 
			select 'clm300' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm300_delta with(nolock) where archived=0 UNION ALL
			select 'clm301' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm301_delta with(nolock) where archived=0 UNION ALL 
			select 'clm102' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.clm102_delta with(nolock) where archived=0 
			 
			/*
			select 'xmm600' as tablename, count(1) as totalrows from AW_SRC.premium_singapore.xmm600_delta with(nolock) where archived=0
			select 'xmm016' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm016 with(nolock) where archived=0 UNION ALL 
			select 'xmm031' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm031 with(nolock) where archived=0 UNION ALL 
			select 'xmm019' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm019 with(nolock) where archived=0 UNION ALL 
			select 'xmm025' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm025 with(nolock) where archived=0 UNION ALL 
			select 'xmm007' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm007 with(nolock) where archived=0 UNION ALL 
			select 'xmm009' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm009 with(nolock) where archived=0 UNION ALL 
			select 'xmm017' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm017 with(nolock) where archived=0 UNION ALL 
			select 'xmm048' as tablename, count(1) as totalrows from aw_src.premium_singapore.xmm048 with(nolock) where archived=0 
			*/
			
			--update results to deltafeedlog table
			UPDATE	l
			SET		l.rows_edw = c.totalrows		

			FROM	#postdeltarowcounts c
					INNER JOIN aW_src.premium_singapore.deltafeedlog l ON c.tablename = l.sourcetable
			WHERE
					l.feeddate = @extractdate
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
                      
