-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: kalido_nextval

CREATE PROCEDURE dbo.kalido_nextval
 --***************************************************************************
 --*  Type:   User-Defined Function
 --*  Desc:   Returns the next value from a sequence table
 --*
 --*  Parameters      Description
 --*  ------------------------------------------------------------------------
 --*  @@sequence  Input string that contains the sequence name
 --*
 --*  Return      The next available value for the supplied sequence
 --***************************************************************************
        @@sequence	nvarchar(100),
        @@sequence_id 	BIGINT OUTPUT
AS
	BEGIN TRANSACTION

               -- return -1 if sequence does not exist
               -- so we will know if someone truncates the table
               set @@sequence_id = -1
              
               UPDATE kalido_sequences
               SET    @@sequence_id = sequence_id = sequence_id + 1
               WHERE  seq = @@sequence

	COMMIT TRANSACTION

        RETURN @@sequence_id
