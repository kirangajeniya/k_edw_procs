-- Database: IPC
-- Schema: dbo
-- Procedure: populate_claims_master_sp

CREATE PROCEDURE dbo.populate_claims_master_sp
AS

/* 
    This procedure populates the Claims Master table.  It is basically a straight copy of the ZKFADF00 table,
    with several transformations and lookups.  As each record gets loaded, it will be assigned a seqential
    value that will be stored as the [claims master key].

    This stored procedure assumes the population of the Claims Master table is a complete refresh, and thus
    truncates the table before loading it.

    Tables Affected:
	-IPCre_Agency_Warehouse.dbo.Claims_Master (Truncate/Insert)

    Stored Procedures Using this:
	-none

    Stored Procedures that are called from here:
	-convert_date_sp 					(transfroms various integer to dates)
	-lookup_name_involvement_key_from_code_sp		(gets various name keys from given codes)
	-lookup_current_policy_key_master_ref_sp		(gets policy key and master ref for the given claim)

    Assumptions:
	-When looking up policy record information... we look up the record that is considered 
	 to be the most current (this is actually handled in the lookup stored procedure).

    Outstanding Issues:
	-none

     Modification History:
	 -JH010423 Updated field lengths on variables to prevent truncation

*/


-- Calculated fields that will be inserted into the Claims Master Record
DECLARE @claims_master_key 		int
DECLARE @policy_master_ref 		char(15)
DECLARE @claim_status_desc		char(20)
DECLARE @claim_event_date		datetime
DECLARE @advised_date		datetime
DECLARE @date_last_seen		datetime
DECLARE @date_loss_from		datetime
DECLARE @date_loss_to		datetime
DECLARE @date_next_review 		datetime
DECLARE @cedant_key		int
DECLARE @loss_broker_key		int
DECLARE @claimant_key		int
DECLARE @last_updated		datetime
DECLARE @policy_key			int
DECLARE @finalised			char(3)

-- Buckets to be filled by fetch of cursor
DECLARE @claim_mast_ref 		char(15)
DECLARE @claim_no 			char(4)
DECLARE @claim_title			char(45)
DECLARE @cause_loss_code		char(3)
--  -JH010423 Updated field lengths on variables to prevent truncation
--DECLARE @cause_loss_desc		char(20)
DECLARE @cause_loss_desc		char(30)  ---JH010423 
DECLARE @cat_id			char(8)
DECLARE @claim_event_date_input 	int
DECLARE @claim_area			char(5)
DECLARE @claim_area_desc		char(15)
DECLARE @advised_date_input		int
DECLARE @date_last_seen_input	int
DECLARE @date_loss_from_input	int
DECLARE @date_loss_to_input		int
DECLARE @date_next_review_input	int
DECLARE @cedant_code		char(8)
DECLARE @loss_broker_code		char(8)
DECLARE @loss_broker_ref1		char(15)
DECLARE @claimant_code		char(8)
DECLARE @last_updated_input		int
DECLARE @last_user			char(10)
DECLARE @claim_master_code		int
DECLARE @policy_master_no		char(6)
DECLARE @policy_master_seq		char(3)
DECLARE @policy_att_date_input	int

--Work Variables
DECLARE @policy_att_date		datetime
DECLARE @finalised_code		char(1)


/* Declare cursor to get all Claims Master information */
BEGIN

DECLARE claims_master_cur CURSOR
FOR
SELECT A.FAFAMR,	--claim master ref
	A.FAFAFN, 	--claim no
	A.FAFATL, 	--claim title
	A.FAFA1L, 	--cause of loss code
	B.FQFQDS, 	--cause of loss desc
	A.FAFA1C, 	--claim catastrophe id
	A.FAFADE, 	--claim event date
	A.FAFAAC, 	--claim area
	C.AAAASD, 	--claim area desc
	A.FAFADA, 	--claim advised date
	A.FAFALS, 	--date last seen
	A.FAFADL, 	--date of loss from
	A.FAFADT, 	--date of loss to
	A.FAFARN, 	--next review date
	A.FAFAIN, 	--assured name code
	A.FAFALB, 	--loss broker code
	A.FAFAB1, 	--loss borker ref1
	A.FAFACC, 	--claimant code
	A.FAFADU,	--date last updated
	A.FAFAUU,	--user last updated
	A.FAFANO, 	--claim master code
	A.FAFANU,	--policy master no
	A.FAFASE,	--policy master seq
	A.FAFAAD	--Attachment Date
FROM 
	IPCre_Agency_Staging.dbo.ZKFADF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZKFQDF00 B ON (A.FAFA1L=B.FQFQCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHAADF00 C ON (A.FAFAAC=C.AAAACD)
ORDER BY A.FAFANO

--truncate table for complete refresh
truncate table IPCre_Agency_Warehouse.dbo.Claims_Master

/* Insert Dummy record into Claims Master table (claims_master_key = 0) */
SELECT @claims_master_key = 0
Insert into IPCre_Agency_Warehouse.dbo.Claims_Master ([claims master key],
						[event date] ,
						[advised date] ,
						[date last seen] ,
						[date of loss from] ,
						[date of loss to] ,
						[next review date] ,
						[cedant key] ,
						[broker key] ,
						[claimant key] ,
						[policy key]) 
					values ( @claims_master_key ,
						'01/01/2039' ,
						'01/01/2039' ,
						'01/01/2039' ,
						'01/01/2039' ,
						'01/01/2039' ,
						'01/01/2039' ,
						0 ,
						0 ,
						0 ,
						0 )

/* Fetch thru cursor and insert into Claims Master table */

OPEN claims_master_cur
FETCH NEXT FROM claims_master_cur
INTO	@claim_mast_ref ,
	@claim_no ,
	@claim_title ,
	@cause_loss_code ,
	@cause_loss_desc ,
	@cat_id ,
	@claim_event_date_input ,
	@claim_area ,
	@claim_area_desc ,
	@advised_date_input ,
	@date_last_seen_input ,
	@date_loss_from_input ,
	@date_loss_to_input ,
	@date_next_review_input ,
	@cedant_code ,
	@loss_broker_code ,
	@loss_broker_ref1 ,
	@claimant_code ,
	@last_updated_input ,
	@last_user ,
	@claim_master_code ,
	@policy_master_no ,
	@policy_master_seq ,
	@policy_att_date_input

/* Start While loop that will continue until cursor is completed */
while @@fetch_Status = 0
begin

	/* get claim status description (CURRENTLY, WE HAVE NO LOOKUP, SO IT WILL BE ASSIGNED THE CODE) */
--	SELECT @claim_status_desc = @claim_status

	/* assign area code to area code desc if it is null */
	IF @claim_area_desc is NULL
		SELECT @claim_area_desc = @claim_area

	/* transform dates from integer to datetime  */
	execute convert_date_sp 	@claim_event_date_input ,  	@claim_event_date output			--claim event date
	execute convert_date_sp 	@advised_date_input ,  		@advised_date output 				--advised date
	execute convert_date_sp 	@date_last_seen_input ,  	@date_last_seen output				--date last seen
	execute convert_date_sp 	@date_loss_from_input ,  	@date_loss_from output 				--date of loss from
	execute convert_date_sp 	@date_loss_to_input ,  		@date_loss_to output 				--date of loss to
	execute convert_date_sp 	@date_next_review_input ,  	@date_next_review output			--date of next review
	execute convert_date_sp 	@policy_att_date_input ,  	@policy_att_date output 				--policy attachment date
	execute convert_date_sp	@last_updated_input ,		@last_updated output				--last updated date

	/* Get name keys */
	execute lookup_name_involvement_key_from_code_sp @cedant_code,		@cedant_key output		--cedant key
	execute lookup_name_involvement_key_from_code_sp @loss_broker_code, 	@loss_broker_key output	--loss broker key
	execute lookup_name_involvement_key_from_code_sp @claimant_code, 		@claimant_key output		--claimant key

	/* Get Policy Key and Master Reference No */
	execute lookup_current_policy_key_master_ref_sp 	@policy_master_no , 
								@policy_master_seq , 
								@policy_key output ,
								@policy_master_ref output

	/* Get Finalised Code from Claims Section (although it resides in section, it users have requested that it should reside here) */
	SELECT @finalised_code = max(A.FBFB3F)	--max indicates 1 will be returned if there is a 0 and 1.  This is the default -Yes
	FROM IPCre_Agency_Staging.dbo.ZKFBDF00 A
	WHERE A.fbfano = @claim_master_code

	exec lookup_code_sp '3rd Mvmt Typ 1 Finalised', 	@finalised_code , 	@finalised  output

	/* Insert Record into Claims Master Table */
	SELECT 	@claims_master_key = @claims_master_key + 1

	INSERT INTO IPCre_Agency_Warehouse.dbo.Claims_Master
	VALUES (	@claims_master_key ,		--claims master key
			@claim_mast_ref ,		--claim #
			@policy_master_ref ,		--policy reference
			@claim_no ,			--claim sequence
			@claim_title ,			--claim title
			@cause_loss_code ,		--cause of loss code
			@cause_loss_desc ,		--cause of loss desc
			@cat_id ,			--catastrophe id
			@claim_event_date ,		--event date
			@claim_area_desc ,		--claim area
			@advised_date ,		--advised date
			@date_last_seen ,		--date last seen
			@date_loss_from ,		--date of loss from
			@date_loss_to ,			--date of loss to
			@date_next_review ,		--next review date
			@cedant_key ,			--cedant key
			@loss_broker_key ,		--broker key
			@loss_broker_ref1 ,		--broker ref1
			@claimant_key ,			--claimant key
			@last_updated ,			--date last updated
			@last_user ,			--last user updated
			@claim_master_code , 		--claim master code
			@policy_key ,			--policy key
			@finalised 			--finalised
		 )
	
	/* Fetch Next record and continue */
	FETCH NEXT FROM claims_master_cur
	INTO	@claim_mast_ref ,
		@claim_no ,
		@claim_title ,
		@cause_loss_code ,
		@cause_loss_desc ,
		@cat_id ,
		@claim_event_date_input ,
		@claim_area ,
		@claim_area_desc ,
		@advised_date_input ,
		@date_last_seen_input ,
		@date_loss_from_input ,
		@date_loss_to_input ,
		@date_next_review_input ,
		@cedant_code ,
		@loss_broker_code ,
		@loss_broker_ref1 ,
		@claimant_code ,
		@last_updated_input ,
		@last_user ,
		@claim_master_code ,
		@policy_master_no ,
		@policy_master_seq ,
		@policy_att_date_input

/* End While Loop */
end

--Update Statistics on Tablee
update statistics IPCre_Agency_Warehouse.dbo.Claims_Master

CLOSE claims_master_cur
DEALLOCATE claims_master_cur


END











































