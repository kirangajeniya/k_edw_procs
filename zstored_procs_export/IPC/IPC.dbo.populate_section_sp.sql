-- Database: IPC
-- Schema: dbo
-- Procedure: populate_section_sp

CREATE PROCEDURE dbo.populate_section_sp 
AS

/* 
    This procedure populates the Section table.  It is basically a straight copy of the ZUSKDF00 table,
    with several transformations and lookups.  As each record gets loaded, it will be assigned a seqential
    value that will be stored as the [section key].

    This stored procedure assumes the population of the Section table is a complete refresh, and thus
    truncates the table before loading it.

    Tables Affected:
	-IPCre_Agency_Warehouse.dbo.Section (Truncate/Insert)

    Stored Procedures Using this:
	-none

    Stored Procedures that are called from here:
	-convert_date_sp

    Assumptions:
	-none

    Outstanding Issues:
	-none

    Modifications: 1/13/2000 -Added participation type and participation group to populate table
	 -JH010423 Updated field lengths on variables to prevent truncation
*/

DECLARE @section_key 			int
DECLARE @section_start_date 			datetime
DECLARE @section_end_date 			datetime
DECLARE @section_title 			char(30)
DECLARE @section_type_code 			char(3)
DECLARE @section_type_desc 			char(20)
-- -JH010423 Updated field lengths on variables to prevent truncation
--DECLARE @section_attachment_basis 		char(5)
DECLARE @section_attachment_basis 		char(15) ---JH010423 
DECLARE @section_master_no 			char(6)
DECLARE @section_master_seq 		char(3)
DECLARE @section_seq 			char(3)
DECLARE @part_type				char(1)
DECLARE @part_group_no			decimal

DECLARE @section_start_date_input 		int
DECLARE @section_end_date_input 		int
DECLARE @section_attachment_basis_code 	char(3)

/* Declare cursor to get all section information */
BEGIN

DECLARE section_cur CURSOR
FOR
SELECT A.SKSKDS, 			--section start date
	A.SKSKDE, 			--section end date
	A.SKSKTL, 			--section title
	A.SKRECD, 			--section type code
	C.RERESD, 			--section type desc
	case A.SKRECD		--section attachment basis code
	  when 'XOL' then A.SKRBCD
	  else null
	end,
	case A.SKRECD		--section attachment basis
   	  when 'XOL' then B.RBBRSD
   	  else null
	end, 
	A.SKMANU,			--section master no
	A.SKMASE, 			--section master seq
	A.SKRKRS, 			--section seq
	A.SKGPMT,			--part type
	A.SKGSGN			--part group
FROM 
	IPCre_Agency_Staging.dbo.ZUSKDF00 A LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHRBDF00 B 
		ON (A.SKRBCD=B.RBRTCD) 
	LEFT OUTER JOIN IPCre_Agency_Staging.dbo.ZHREDF00 C ON (A.SKRECD=C.RERECD)
ORDER BY A.SKMANU, A.SKMASE, A.SKSKDE DESC, A.SKSKDS DESC

--truncate table for complete refresh
truncate table IPCre_Agency_Warehouse.dbo.Section

/* Insert Dummy record into Section table (section_key = 0) */
SELECT @section_key = 0
Insert into IPCre_Agency_Warehouse.dbo.Section ([section key], [section start date], [section end date]) values (@section_key, '01/01/2039', '01/01/2039')

/* Fetch thru cursor and insert into Section table */

OPEN section_cur
FETCH NEXT FROM section_cur
INTO 	@section_start_date_input ,
	@section_end_date_input ,
	@section_title ,
	@section_type_code ,
	@section_type_desc ,
	@section_attachment_basis_code ,
	@section_attachment_basis ,
	@section_master_no ,
	@section_master_seq ,
	@section_seq ,
	@part_type ,
	@part_group_no

/* Start While loop that will continue until cursor is completed */
while @@fetch_Status = 0
begin

	SELECT 	@section_key = @section_key + 1

	IF (@section_attachment_basis) is null AND (@section_type_code = 'XOL')	
		SELECT @section_attachment_basis = @section_attachment_basis_code

	/* transform date from integer to datetime */
	execute convert_date_sp @section_start_date_input,  @section_start_date output
	execute convert_date_sp @section_end_date_input,  @section_end_date output

	INSERT INTO IPCre_Agency_Warehouse.dbo.Section
	VALUES (@section_key ,		--section key
 		@section_start_date ,		--section start date
 		@section_end_date ,		--section end date
 		@section_title ,			--section title
 		@section_type_code ,		--section type code
 		@section_type_desc ,		--section type desc

 		@section_attachment_basis ,	--section attachment basis
 		@section_master_no ,		--section master no
 		@section_master_seq ,		--section master seq
 		@section_seq , 			--section seq
		@part_type ,			--part type
		@part_group_no )		--part_group_no
	
	/* Fetch Next record and continue */
	FETCH NEXT FROM section_cur
	INTO 	@section_start_date_input ,
		@section_end_date_input ,
		@section_title ,
		@section_type_code ,
		@section_type_desc ,
		@section_attachment_basis_code ,
		@section_attachment_basis ,
		@section_master_no ,
		@section_master_seq ,
		@section_seq ,
		@part_type ,
		@part_group_no
/* End While Loop */
end

--Update Statistics on Tablee
update statistics IPCre_Agency_Warehouse.dbo.Section

CLOSE section_cur
DEALLOCATE section_cur


END



















