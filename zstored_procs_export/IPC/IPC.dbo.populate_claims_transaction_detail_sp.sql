-- Database: IPC
-- Schema: dbo
-- Procedure: populate_claims_transaction_detail_sp

CREATE PROCEDURE dbo.populate_claims_transaction_detail_sp 
AS

/* 
    This procedure populates the Claims Transaction Detail table.  It is basically a straight copy of the .ZKG3DF00 table,
    with several transformations and lookups.  As each record gets loaded, it will be assigned a seqential
    value that will be stored as the [claims section key].  This procedure also populates the Work_Claims_Measures_and_Keys
    table which is used for loading the fact table.

    This stored procedure assumes the population of the Claims Transaction Detail table is a complete refresh, and thus
    truncates the table before loading it.
 
    Tables Affected:
	-IPCre_Agency_Warehouse.dbo.Claims_Transaction_Detail (Truncate/Insert)
	-IPCre_Agency_Warehouse.dbo.Work_Claims_Measures_and_Keys (Truncate/Insert)

    Stored Procedures Using this:
	-none

    Stored Procedures that are called from here:
	-convert_date_sp
	-lookup_code_sp

    Assumptions:
	-none

    Outstanding Issues:
	-none

    Modifications:
	-12/6/99: Reversed Movement and transaction amount signs for reporting purposes.  See NC991206
	- -JH010423 Updated field lengths on variables to prevent truncation
*/

-- Calculated Fields that will be inserted into the Claims Trans Amt Record
DECLARE @claim_trans_dtl_key		int
DECLARE @payment_os		char(13)
DECLARE @outstanding_loss_date	datetime

-- Buckets to be filled by fetch of cursor
DECLARE @amount_code		char(3)
DECLARE @movement1			char(3)
DECLARE @movement2			char(3)
---JH010423 Updated field lengths on variables to prevent truncation
---DECLARE @movement_type		char(25)
DECLARE @movement_type 		char(30) -- JH010423
DECLARE @payment_os_code		char(1)
DECLARE @outstanding_loss_date_input int
DECLARE @fgu_ind_code		char(1)
DECLARE @fgu_ind			char(20)
DECLARE @claim_master_code		int
DECLARE @claim_section_code		int
DECLARE @claim_trans_hdr_code	int
DECLARE @claim_trans_amt_code	int
DECLARE @usd_movement_amt		float
DECLARE @usd_trans_amt		float
DECLARE @orig_cur_movement_amt	float
DECLARE @orig_cur_trans_amt		float

--Work Variables

BEGIN

/* Declare Cursor to get all Claims Trans Amt Information */
DECLARE claims_trans_dtl_cur CURSOR
FOR 
SELECT A.G3AMCD, 	--Amount Code	
	A.G3G3M1, 	--Movement 1 Code
	A.G3G3M2, 	--Movement 2 Code
	B.FOFODS, 	--Movement Type
	A.G3G3PO, 	--Payment/OS Code
	A.G3G3P2,	--From Ground Up Indicator Code
	A.G3OLDT, 	--Outstanding Loss Date Input
	A.G3FANO, 	--Claim Master Code
	A.G3FBCD, 	--Claim Section Code
	A.G3F3CD, 	--Claim Trans Hdr Code
	A.G3F8CD, 	--Claim Trans Amt Code
	A.G3F8MB, 	--Claim USD Movement Amount
	A.G3F8TB, 	--Claim USD Transaction Amount
	A.G3F8MO, 	--Claim Original Cur Movement Amount
	A.G3F8TO 	--Claim Original Cur Transaction Amount
FROM IPCre_Agency_Staging.dbo.ZKG3DF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZKFODF00 B 
	ON (A.G3G3M2=B.FOFOCD AND A.G3G3M1=B.FOFNCD)
ORDER BY A.G3FANO, A.G3FBCD, A.G3F3CD, A.G3F8CD

-- Truncate tables for a complete refresh
truncate table IPCre_Agency_Warehouse.dbo.Claims_Transaction_Detail
truncate table IPCre_Agency_Warehouse.dbo.Work_Claims_Measures_and_Keys

/*Insert Dummy record into Claims Transaction Detail (@claims_trans_dtl_key = 0) */
SELECT @claim_trans_dtl_key = 0
Insert into IPCre_Agency_Warehouse.dbo.Claims_Transaction_Detail ([claim trans dtl key]) Values ( @claim_trans_dtl_key )

/* Fetch thru cursor and insert into Claims Trans Dtl table */
OPEN claims_trans_dtl_cur
FETCH NEXT FROM claims_trans_dtl_cur 
INTO 	@amount_code	,
	@movement1	,
	@movement2	 ,
	@movement_type ,
	@payment_os_code ,
	@fgu_ind_code ,
	@outstanding_loss_date_input ,
	@claim_master_code ,
	@claim_section_code ,
	@claim_trans_hdr_code ,
	@claim_trans_amt_code ,
	@usd_movement_amt ,
	@usd_trans_amt ,
	@orig_cur_movement_amt ,
	@orig_cur_trans_amt

/* Start While Loop that will continue until cursor is completed */
WHILE @@fetch_status = 0
BEGIN

	/* Lookup Dates */

	execute convert_date_sp	@outstanding_loss_date_input , 		@outstanding_loss_date output		--outstanding loss date

	/* Lookup Codes */
	execute lookup_code_sp 'Payment or O/S ?' ,	@payment_os_code ,	@payment_os output			--payment/os
	execute lookup_code_sp 'FGU Summary ?',	@fgu_ind_code ,	@fgu_ind output				--fgu_ind 	/* Insert Record into Claims Transaction Amounts table */
	SELECT @claim_trans_dtl_key = @claim_trans_dtl_key + 1

	INSERT INTO IPCre_Agency_Warehouse.dbo.Claims_Transaction_Detail
	VALUES (	@claim_trans_dtl_key ,		--claim trans dtl key
			@amount_code ,		--amount code
			@movement1 ,			--claim trans type 1
			@movement2 ,			--claim trans type 2
			@movement_type ,		--claim trans type
			@payment_os ,			--payment/os
			@fgu_ind ,			--fgu ind
			@outstanding_loss_date ,	--outstanding loss date
			@claim_master_code ,		--claim master code
			@claim_section_code ,		--claim section code
			@claim_trans_hdr_code ,	--claim trans hdr code
			@claim_trans_amt_code )	--claim trans amt code

	/* NC991206: Commenting this code out, and replacing with code that multiplies amounts by -1.  This
	    is for reporting requirements.

	INSERT INTO IPCre_Agency_Warehouse.dbo.Work_Claims_Measures_and_Keys
	VALUES (	@claim_trans_dtl_key ,		--claim trans dtl key
			@amount_code ,		--amount code
			@usd_movement_amt ,		--usd movement amount
			@usd_trans_amt ,		--usd transaction amount
			@orig_cur_movement_amt ,	--orig cur movement amount
			@orig_cur_trans_amt )		--orig cur transaction amount
	*/

	/* Insert Record into work table to store claims measures */
	INSERT INTO IPCre_Agency_Warehouse.dbo.Work_Claims_Measures_and_Keys
	VALUES (	@claim_trans_dtl_key ,		--claim trans dtl key
			@amount_code ,		--amount code
			@usd_movement_amt * -1 ,	--usd movement amount
			@usd_trans_amt * -1,		--usd transaction amount
			@orig_cur_movement_amt * -1,	--orig cur movement amount
			@orig_cur_trans_amt * -1 )	--orig cur transaction amount

	/* Fetch Next Record and Continue */
	FETCH NEXT FROM claims_trans_dtl_cur 
	INTO 	@amount_code	,
		@movement1	,
		@movement2	 ,
		@movement_type ,
		@payment_os_code ,
		@fgu_ind_code ,
		@outstanding_loss_date_input ,
		@claim_master_code ,
		@claim_section_code ,
		@claim_trans_hdr_code ,
		@claim_trans_amt_code ,
		@usd_movement_amt ,
		@usd_trans_amt ,
		@orig_cur_movement_amt ,
		@orig_cur_trans_amt

/* End While Loop */
END

--Update Statistics on Tablee
update statistics IPCre_Agency_Warehouse.dbo.Claims_Transaction_Detail
update statistics IPCre_Agency_Warehouse.dbo.Work_Claims_Measures_and_Keys

CLOSE claims_trans_dtl_cur
DEALLOCATE claims_trans_dtl_cur

END











