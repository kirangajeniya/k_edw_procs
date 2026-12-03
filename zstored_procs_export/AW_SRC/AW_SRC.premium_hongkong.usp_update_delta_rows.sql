-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_update_delta_rows


CREATE PROCEDURE [premium_hongkong].[usp_update_delta_rows]
(
 @sourcetable VARCHAR(20) ,
 @extractdate VARCHAR(10)
)

/******
04-06-2020 Punna Reddy Acm&Accumulation tables delta load
*******/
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
				FROM	AW_SRC.premium_hongkong.uwm100_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm100_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm100_delta
				SET		archived = 1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--uwm120--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm120_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm120_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm120_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;


				--uwm130--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm130_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm130_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
																		AND p.itemno = c.itemno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm130_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--uwm200--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm200_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm200_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND ISNULL(p.csftq,'F')	 = ISNULL(c.csftq,'F')--Punna
																		AND ISNULL(p.rico,'0000') = ISNULL(c.rico,'0000')
																		AND p.c_enct = c.c_enct
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

				--uwd200--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwd200_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwd200_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND ISNULL(p.csftq,'F')	 = ISNULL(c.csftq,'F')
																		AND ISNULL(p.rico,'0000') = ISNULL(c.rico,'0000')
																		AND p.c_enct = c.c_enct
																		AND p.riskgp = c.riskgp
																		AND p.riskno = c.riskno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwd200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

			--uwd141--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwd141_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwd141_delta p ON ISNULL(p.prov_n,'-9999')  =ISNULL(c.prov_n,'-9999')
																			 AND ISNULL(p.dist_n,'-1') =ISNULL(c.dist_n,'-1')
																			AND ISNULL(p.blok_n,'BLK')=ISNULL(c.blok_n,'BLK')
																			AND p.policy = c.policy
																			AND p.rencnt=c.rencnt
																			AND p.riskgp =c.riskgp
																			AND p.riskno =c.riskno
																			AND p.endcnt =c.endcnt
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwd141_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

			    --uwm304--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm304_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm304_delta p ON p.policy = c.policy
																		AND p.rencnt = c.rencnt
																		AND p.endcnt = c.endcnt
																		AND p.riskgp  = c.riskgp
																		AND p.riskno = c.riskno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm304_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

			   --uwm500--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm500_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm500_delta p ON ISNULL(p.prov_n,'-9999')  =ISNULL(c.prov_n,'-9999')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm500_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				--uwm501--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm501_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm501_delta p ON ISNULL(p.prov_n,'-9999')  =ISNULL(c.prov_n,'-9999')
						                                                  AND  ISNULL(p.dist_n,'-1') =ISNULL(c.dist_n,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm501_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				--uwm502--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm502_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm502_delta p ON ISNULL(p.prov_n,'-9999')  =ISNULL(c.prov_n,'-9999')
						                                                  AND  ISNULL(p.dist_n,'-1') =ISNULL(c.dist_n,'-1')
																		  AND ISNULL(p.blok_n,'BLK')=ISNULL(c.blok_n,'BLK')
																		  AND ISNULL(p.effdat,'9999-12-31') = ISNULL(c.effdat,'9999-12-31')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm502_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

				--uwm503--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.uwm503_delta c
						INNER JOIN AW_SRC.premium_hongkong.uwm503_delta p ON ISNULL(p.prov_n,'-9999')  =ISNULL(c.prov_n,'-9999')
						                                                  AND ISNULL(p.dist_n,'-1') =ISNULL(c.dist_n,'-1')
																		  AND ISNULL(p.town_n,'-1') = ISNULL(c.town_n,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.uwm503_delta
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
				FROM	AW_SRC.premium_hongkong.clm100_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm100_delta p ON c.claim = p.claim
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.clm100_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm110--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm110_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm110_delta p ON c.claim = p.claim
																	AND ISNULL(c.clmant,-1) = ISNULL(p.clmant,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.clm110_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm120--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm120_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm120_delta p ON c.claim = p.claim
																	and ISNULL(c.clmant,-1) = ISNULL(p.clmant,-1)
																	and ISNULL(c.clitem,-1) = ISNULL(p.clitem,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.clm120_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm130--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm130_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm130_delta p ON	p.claim = c.claim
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

				UPDATE	AW_SRC.premium_hongkong.clm130_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm131 (no updates done at source)
                --Handle Deleted reserves - [03050219Punna Reddy]
				--DELETE records with zero reserve amount, i.e. when both clm131.res & res_r are zero
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm131_delta AS c
						INNER JOIN AW_SRC.premium_hongkong.clm131_delta AS p ON	p.claim = c.claim
																		AND ISNULL(p.clmant,-1) = ISNULL(c.clmant,-1)
																		AND ISNULL(p.clitem,-1) = ISNULL(c.clitem,-1)
																		AND ISNULL(p.cpc_cd,'0') = ISNULL(c.cpc_cd,'0')
																		AND p.[trndat] = c.[trndat]
																		AND ISNULL(p.[res],'0.00') = ISNULL(c.[res],'0.00')
																		AND ISNULL(p.[entid],'NA') = ISNULL(c.[entid],'NA')
																		AND p.[entdat] = c.[entdat]
																		AND p.[enttim] = c.[enttim]
																		AND ISNULL(p.[res_r],'0.00') = ISNULL(c.[res_r],'0.00')

				WHERE	c.coperation IN ('D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 
						AND p.res = 0.0
						AND p.res_r = 0.0;

				UPDATE	AW_SRC.premium_hongkong.clm131_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--clm301
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm301_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm301_delta p ON	p.claim = c.claim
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

				UPDATE	AW_SRC.premium_hongkong.clm301_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm300
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm300_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm300_delta p ON p.claim = c.claim
																	AND ISNULL(p.csftq,'0') = ISNULL(c.csftq,'0')			
																	AND ISNULL(p.rico,'0') = ISNULL(c.rico,'0')					
																	AND ISNULL(p.vcount,-1) = ISNULL(c.vcount,-1)
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_hongkong.clm300_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm200
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm200_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm200_delta p ON ISNULL(p.trnty1,'00') = ISNULL(c.trnty1,'00')
																	AND p.docno = c.docno
																	AND p.branch = c.branch
																	AND ISNULL(p.syid,'-1') = ISNULL(c.syid,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_hongkong.clm200_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;

				--clm102
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.clm102_delta c
						INNER JOIN AW_SRC.premium_hongkong.clm102_delta p ON p.claim =c.claim
																	AND p.stdat = c.stdat
																	AND p.entdat = c.entdat
																	AND ISNULL(p.enttim,'-1') = ISNULL(c.enttim,'-1')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0

				UPDATE	AW_SRC.premium_hongkong.clm102_delta				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate;
	END

	
	if (@sourcetable = 'xmm')
	BEGIN
				
				--xmm600--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm600_delta c
						INNER JOIN AW_SRC.premium_hongkong.xmm600_delta p ON p.acno = c.acno
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm600_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				/*
				--xmm016--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm016 c
						INNER JOIN AW_SRC.premium_hongkong.xmm016 p ON p.class = c.class
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm016
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

				--xmm017--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm017 c
						INNER JOIN AW_SRC.premium_hongkong.xmm017 p ON p.uom_c = c.uom_c
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm017
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--xmm019--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm019 c
						INNER JOIN AW_SRC.premium_hongkong.xmm019 p ON p.polsta = c.polsta
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm019
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				
				--xmm025--
				--the table is archived and not updated in the source system
				/*
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm025 c
						INNER JOIN AW_SRC.premium_hongkong.xmm025 p ON p.treaty = c.treaty
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm025
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				*/
					
				--xmm031--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm031 c
						INNER JOIN AW_SRC.premium_hongkong.xmm031 p ON p.poltyp = c.poltyp
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm031
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
						
				--xmm048--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm048 c
						INNER JOIN AW_SRC.premium_hongkong.xmm048 p ON p.styp = c.styp
																	and p.sval = c.sval
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm048
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
						
				--xmm007--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm007 c
						INNER JOIN AW_SRC.premium_hongkong.xmm007 p ON p.loss = c.loss
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm007
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
						
				--xmm009--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.xmm009 c
						INNER JOIN AW_SRC.premium_hongkong.xmm009 p ON p.loss2 = c.loss2
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.xmm009
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;
				*/
						
	END
	
		if (@sourcetable = 'acm')
	BEGIN
				
				--acm001--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.acm001_delta c
						INNER JOIN AW_SRC.premium_hongkong.acm001_delta p ON ISNULL(p.acno,'-1') = ISNULL(c.acno,'-1')
																		AND ISNULL(p.trnty1,'00') = ISNULL(c.trnty1,'00')
																		AND ISNULL(p.docno,0) = ISNULL(c.docno,0)
																		AND p.branch = c.branch
																		AND ISNULL(p.syid,'0') = ISNULL(c.syid,'0')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.acm001_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

			   --acm002--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.acm002_delta c
						INNER JOIN AW_SRC.premium_hongkong.acm002_delta p ON ISNULL(p.acno,'-1') = ISNULL(c.acno,'-1')
																		AND ISNULL(p.trnty1,'00') = ISNULL(c.trnty1,'00')
																		AND ISNULL(p.docno,0) = ISNULL(c.docno,0)
																		AND p.branch = c.branch
																		AND ISNULL(p.entdat,'9999-12-31') = ISNULL(c.entdat,'9999-12-31')
																		AND ISNULL(p.enttim,'-1') = ISNULL(c.enttim,'-1')
																		AND ISNULL(p.syid,'0') = ISNULL(c.syid,'0')
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.acm002_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

			   --acd001--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.acd001_delta c
						INNER JOIN AW_SRC.premium_hongkong.acd001_delta p ON p.recseq = c.recseq
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.acd001_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

				--acd002--
				UPDATE	p
				SET		p.archived = 1 ,
						p.lastmodified_date = GETDATE()
				FROM	AW_SRC.premium_hongkong.acd002_delta c
						INNER JOIN AW_SRC.premium_hongkong.acd002_delta p ON p.recseq = c.recseq
				WHERE	c.coperation IN ('U' ,'D')
						AND c.sourcefile_date = @filedate
						AND p.sourcefile_date < @filedate
						AND p.archived = 0 ;

				UPDATE	AW_SRC.premium_hongkong.acd002_delta
				SET		archived =1 ,
						lastmodified_date = GETDATE()
				WHERE	cOperation='D' 
						AND sourcefile_date = @filedate ;

END
	if (@sourcetable = 'deltafeedlog')
	BEGIN
			--initialize #postdeltarowcounts table
			SELECT cast('' as varchar(50)) as tablename,0 as totalrows into #postdeltarowcounts where 1=0 ;

			--populate rowscounts
			insert into #postdeltarowcounts (tablename, totalrows)
			select 'uwm100' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm100_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm120' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm120_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm130' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm130_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm200' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm200_delta with(nolock) where archived=0 UNION ALL 
			select 'uwd200' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwd200_delta with(nolock) where archived=0 UNION ALL 
			select 'uwd141' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwd141_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm304' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm304_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm500' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm500_delta with(nolock) where archived=0 UNION ALL 
			SELECT 'uwm501' AS tablename, COUNT(1) AS totalrows FROM AW_SRC.premium_hongkong.uwm501_delta WITH(NOLOCK) WHERE archived=0 UNION ALL 
            select 'uwm502' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm502_delta with(nolock) where archived=0 UNION ALL 
			select 'uwm503' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.uwm503_delta with(nolock) where archived=0 UNION ALL 

			select 'clm100' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm100_delta with(nolock) where archived=0 UNION ALL 
			select 'clm110' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm110_delta with(nolock) where archived=0 UNION ALL 
			select 'clm120' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm120_delta with(nolock) where archived=0 UNION ALL 
			select 'clm200' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm200_delta with(nolock) where archived=0 UNION ALL 
			select 'clm130' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm130_delta with(nolock) where archived=0 UNION ALL 
			select 'clm131' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm131_delta with(nolock) where archived=0 UNION ALL 
			select 'clm300' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm300_delta with(nolock) where archived=0 UNION ALL
			select 'clm301' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm301_delta with(nolock) where archived=0 UNION ALL 
			select 'clm102' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.clm102_delta with(nolock) where archived=0 UNION ALL
			 
			select 'xmm600' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.xmm600_delta with(nolock) where archived=0 UNION ALL
			select 'acm001' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.acm001_delta with(nolock) where archived=0 UNION ALL
			select 'acm002' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.acm002_delta with(nolock) where archived=0 UNION ALL
			select 'acd001' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.acd001_delta with(nolock) where archived=0 UNION ALL
			select 'acd002' as tablename, count(1) as totalrows from AW_SRC.premium_hongkong.acd002_delta with(nolock) where archived=0 
			/*
			SELECT 'xmm016' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm016 with(nolock) where archived=0 UNION ALL 
			select 'xmm031' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm031 with(nolock) where archived=0 UNION ALL 
			select 'xmm019' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm019 with(nolock) where archived=0 UNION ALL 
			select 'xmm025' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm025 with(nolock) where archived=0 UNION ALL 
			select 'xmm007' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm007 with(nolock) where archived=0 UNION ALL 
			select 'xmm009' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm009 with(nolock) where archived=0 UNION ALL 
			select 'xmm017' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm017 with(nolock) where archived=0 UNION ALL 
			select 'xmm048' as tablename, count(1) as totalrows from aw_src.premium_hongkong.xmm048 with(nolock) where archived=0 
			*/
			--update results to deltafeedlog table
			UPDATE	l
			SET		l.rows_edw = c.totalrows		

			FROM	#postdeltarowcounts c
					INNER JOIN aW_src.premium_hongkong.deltafeedlog l ON c.tablename = l.sourcetable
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
                      
