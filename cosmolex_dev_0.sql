

IF object_ID(N'[dbo].[DropSchema]') IS NOT NULL 
           DROP PROCEDURE [dbo].[DropSchema]
GO
CREATE PROCEDURE [dbo].[DropSchema]
(
  @schemaName varchar(100)  
  ,@onlyObjects bit = 0
  ,@database varchar(200) = null
  ,@whatIf bit = 1
)
AS
BEGIN   
	SET NOCOUNT ON;
		
	if @database is null
	begin
		set @database = '[' + DB_NAME() + ']'
	end	
	
	-- I have to execute using dynamic SQL because there's no way of doing a Use [Database] dynamicaly :(
	
	declare @getDropCommandSql nvarchar(max)
	
	set @getDropCommandSql = 
	'
	use ' + @database + '
	
	set @dropSqlCommand = ''''
	
	-- Foreign Keys referencing a PK in the target schema
	
	select @dropSqlCommand = @dropSqlCommand
		+ ''ALTER TABLE [''+SCHEMA_NAME(fk.schema_id)+''].[''+OBJECT_NAME(fk.parent_object_id)+''] DROP CONSTRAINT [''+ fk.name
		+ '']'' + CHAR(13)
	from sys.foreign_keys fk
	join sys.tables t on t.object_id = fk.referenced_object_id
	where t.schema_id = schema_id(@schemaName)
		   and fk.schema_id <> t.schema_id
	order by fk.name desc
		 
	-- Default Constraints, Check Constraints and Foreign Keys

	select @dropSqlCommand = @dropSqlCommand
		+ ''ALTER TABLE [''+schema_name(t.schema_id)+''].[''+OBJECT_NAME(fk.parent_object_id)+''] DROP CONSTRAINT [''+ fk.[Name]
		+ '']'' + CHAR(13)
	from sys.objects fk
	  join sys.tables t on t.object_id = fk.parent_object_id
	where t.schema_id = schema_id(@schemaName)
	  and fk.type IN (''D'', ''C'', ''F'')
	   
	-- Drop sequences

	select @dropSqlCommand = @dropSqlCommand
		+ ''DROP SEQUENCE [''+schema_name(s.schema_id)+''].[''+s.name+'']'' + CHAR(13)
		from sys.objects s
	where s.schema_id = schema_id(@schemaName)
	  and s.type = ''SO''
	   
	-- Drop remaining objects   
	
	SELECT @dropSqlCommand = @dropSqlCommand
		+ CASE 
			WHEN SO.type=''PK'' THEN ''ALTER TABLE [''+SCHEMA_NAME(SO.schema_id)+''].[''+OBJECT_NAME(SO.parent_object_id)+''] DROP CONSTRAINT [''+ SO.name + '']''
			WHEN SO.type=''U'' THEN ''DROP TABLE [''+SCHEMA_NAME(SO.schema_id)+''].[''+ SO.[Name] + '']''
			WHEN SO.type=''V'' THEN ''DROP VIEW  [''+SCHEMA_NAME(SO.schema_id)+''].[''+ SO.[Name] + '']''
			WHEN SO.type=''P'' THEN ''DROP PROCEDURE  [''+SCHEMA_NAME(SO.schema_id)+''].[''+ SO.[Name] + '']''         
			WHEN SO.type=''TR'' THEN ''DROP TRIGGER  [''+SCHEMA_NAME(SO.schema_id)+''].[''+ SO.[Name] + '']''
			WHEN SO.type  IN (''FN'', ''TF'',''IF'',''FS'',''FT'') THEN ''DROP FUNCTION  [''+SCHEMA_NAME(SO.schema_id)+''].[''+ SO.[Name] + '']''
		END
		+ CHAR(13)
	FROM SYS.OBJECTS SO
	WHERE SO.schema_id = schema_id(@schemaName)
	  AND SO.type IN (''PK'', ''FN'', ''TF'', ''TR'', ''V'', ''U'', ''P'')
	ORDER BY CASE WHEN type = ''PK'' THEN 1
		  WHEN type in (''FN'', ''TF'', ''P'',''IF'',''FS'',''FT'') THEN 2
		  WHEN type = ''TR'' THEN 3
		  WHEN type = ''V'' THEN 4
		  WHEN type = ''U'' THEN 5
		ELSE 6
		  END

	-- Drop the Schema
	
	if (@onlyObjects = 0)
	begin
		SELECT top 1 @dropSqlCommand = @dropSqlCommand
			+ ''DROP SCHEMA '' + @schemaName
			+ CHAR(13)
		FROM SYS.OBJECTS SO
		WHERE SO.schema_id = schema_id(@schemaName)
	end
	
	if (@dropSqlCommand is not null and @dropSqlCommand <> '''')
		set @dropSqlCommand = ''USE '' + @database + char(13) + @dropSqlCommand				
	'	
		
	declare @dropSqlCommand nvarchar(max)
	
	exec sp_executesql @query = @getDropCommandSql 
		, @params = N'@schemaName varchar(100), @onlyObjects bit, @database varchar(200), @dropSqlCommand nvarchar(max) output' 			
		, @schemaName = @schemaName
		, @onlyObjects = @onlyObjects
		, @database = @database
		, @dropSqlCommand = @dropSqlCommand output
	
	if (@dropSqlCommand is null or @dropSqlCommand = '')
	begin
		raiserror ('Found no object for schema "%s" on database "%s".', 0, 1, @schemaName, @database)
		return
	end
	
	-- Executes the commands
	if (@whatIf = 1)
	begin	
		raiserror ('%s', 0, 1, @dropSqlCommand)
	end
	else
	begin		
		exec sp_executesql @query = @dropSqlCommand 	
	end	  

END

GO


IF object_ID(N'[dbo].[Insert_EWUserSecurityPin]') IS NOT NULL 
           DROP PROCEDURE [dbo].[Insert_EWUserSecurityPin]
GO
CREATE Procedure dbo.Insert_EWUserSecurityPin
	@userGUID uniqueidentifier,
	@userSecurePin NVARCHAR(MAX),
	@decryptionKey NVARCHAR(Max),
	@createdOn datetime = null,
	@createdBy int = null,
	@updatedOn datetime = null,
	@updatedBy int = null
AS
BEGIN
	INSERT INTO dbo.EWUserSecurityPin
	(
		UserGUID,
		UserSecurePin,
		DecryptionKey,
		CreatedOn,
		CreatedBy,
		UpdatedOn,
		UpdatedBy
	)
	VALUES
	(
		@userGUID,
		@userSecurePin,
		@decryptionKey,
		@createdOn,
		@createdBy,
		@updatedOn,
		@updatedBy
	)
END
GO


IF object_ID(N'[dbo].[Get_Single_EWUserSecurityPin]') IS NOT NULL 
           DROP PROCEDURE [dbo].[Get_Single_EWUserSecurityPin]
GO
CREATE Procedure dbo.Get_Single_EWUserSecurityPin
	@userGUID uniqueidentifier
AS
BEGIN
	SELECT
		UserGUID,
		UserSecurePin,
		DecryptionKey,
		CreatedOn,
		CreatedBy,
		UpdatedOn,
		UpdatedBy
	FROM dbo.EWUserSecurityPin
	WHERE UserGuid = @userGUID
END
GO


IF object_ID(N'[dbo].[ClearTable]') IS NOT NULL 
           DROP PROCEDURE [dbo].[ClearTable]
GO
CREATE Procedure [dbo].[ClearTable]
(
@TableName nvarchar(512)
)
as
Begin
--Declare @TableName AS NVARCHAR(512)
Declare @Sql AS NVARCHAR(max)
Declare @Max int

SET @Sql =  'IF (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = ''dbo'' 
                 AND  TABLE_NAME = '''+@TableName+'History'')) BEGIN DELETE FROM '+@TableName+'History END'
--PRINT @Sql
exec sp_executesql @Sql

SET @Sql =  'IF (EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = ''dbo'' 
                 AND  TABLE_NAME = '''+@TableName+'History'')) BEGIN EXEC [ReseedTable] '+@TableName+'History END'
--PRINT @Sql
exec sp_executesql @Sql

SET @Sql =  'DELETE FROM '+@TableName
exec sp_executesql @Sql

SET @Sql =  '[ReseedTable] '+@TableName
exec sp_executesql @Sql


End

GO


IF object_ID(N'[dbo].[Delete_Family_Student_Mapping]') IS NOT NULL 
           DROP PROCEDURE [dbo].[Delete_Family_Student_Mapping]
GO
Create Procedure [dbo].[Delete_Family_Student_Mapping]
(
@Id int
)
as
Begin
    update Family_Student_Mapping set
    IsDeleted = 1,
    UpdatedDate = GETDATE()
    where Id = @Id;
    select @Id;
 End

GO


IF object_ID(N'[dbo].[DeleteSchoolDocsBySchoolId]') IS NOT NULL 
           DROP PROCEDURE [dbo].[DeleteSchoolDocsBySchoolId]
GO

CREATE Procedure [dbo].[DeleteSchoolDocsBySchoolId]
(
    @SchoolId int
)
AS
BEGIN
	  DELETE FROM School_Documents where SchoolId = @SchoolId
END

GO


IF object_ID(N'[dbo].[GetClassAcademicYearTermData]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetClassAcademicYearTermData]
GO
CREATE PROCEDURE [dbo].[GetClassAcademicYearTermData]
    @TermId INT,
    @AcademicYearId INT
AS
BEGIN
    SELECT 
        cat.*, 
        ay.Name AS academic_year_name  -- Assuming the name of the academic year is stored in the 'Name' column
    FROM 
        ClassAcademicYearTerm cat
    JOIN 
        AcademicYear ay ON cat.AcademicYearId = ay.Id  -- Correct column names in the JOIN
    WHERE 
        cat.TermId = @TermId AND ay.Id = @AcademicYearId;  -- Use TermId from ClassAcademicYearTerm
END;

GO


IF object_ID(N'[dbo].[GetClassByName]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetClassByName]
GO
Create Procedure [dbo].[GetClassByName]
(
@SchoolId int,
@ClassName nvarchar(512)
)

as

Begin
Select * from Class where SchoolId = @SchoolId and ClassName = @ClassName

End

GO


IF object_ID(N'[dbo].[GetEmailTemplates]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetEmailTemplates]
GO
Create Procedure [dbo].[GetEmailTemplates]

as

Begin
Select * from EmailTemplate Where IsActive = 1 and IsDeleted = 0
End

GO


IF object_ID(N'[dbo].[GetSchoolsByState]') IS NOT NULL 
           DROP PROCEDURE [dbo].[GetSchoolsByState]
GO
Create Procedure [dbo].[GetSchoolsByState](
 @StateId int = 0
)AS
Begin
  Select 
	Id,
	[Name] 
  From School 
  Where (@StateId = 0 Or StateId = @StateId)
  And IsActive = 1 And IsNUll(IsDeleted,0) = 0 
  Order By [Name] Asc;
End

GO


IF object_ID(N'[dbo].[InsertUserRole]') IS NOT NULL 
           DROP PROCEDURE [dbo].[InsertUserRole]
GO
Create Procedure [dbo].[InsertUserRole]
(
@Id int,
@UserId int,
@RoleId int,
@IsActive bit,
@CreatedBy int,
@CreatedDate datetime,
@UpdatedBy int,
@UpdatedDate datetime
)

as 
BEGIN
INSERT INTO UserRoles(UserId,RoleId,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate)
VALUES (@UserId,@RoleId,1,@CreatedBy,GETDATE(),@UpdatedBy,GETDATE())

Set @Id = SCOPE_IDENTITY()
Select @Id

END

GO


IF object_ID(N'[dbo].[ReseedTable]') IS NOT NULL 
           DROP PROCEDURE [dbo].[ReseedTable]
GO
CREATE Procedure [dbo].[ReseedTable]
(
@TableName nvarchar(512)
)
as
Begin
--Declare @TableName AS NVARCHAR(512)
Declare @Sql AS NVARCHAR(max)
Declare @Max int

SET @Sql =  'select @max=max([Id]) from ['+@TableName+']'
exec sp_executesql @Sql, N'@max int out', @Max out

if @max IS NULL   --check when max is returned as null
  SET @max = 0

SET @Sql = 'DBCC CHECKIDENT ('+'''['+@TableName+']'', RESEED, '+CAST(@max AS NVARCHAR(MAX))+')'

PRINT @Sql
exec sp_executesql @Sql

End

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressClassEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressClassEducatorRpt]
GO
CREATE Procedure [dbo].[sp_ActivityTrackerProgressClassEducatorRpt]
(
@AcademicYear NVARCHAR(25),
@SchoolId int = 0,
@CurrentUserId int = 0
)
as
BEGIN
DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearClassIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)

DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), ClassName NVARCHAR(50), ClassId int, TeacherId int, TeacherName NVARCHAR(200),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), ClassName NVARCHAR(50), ClassId int, TeacherId int, TeacherName NVARCHAR(200),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

Declare @ClassId int
Declare @TeacherId int
Declare @ClassName nvarchar(50)
Declare @TeacherName nvarchar(100)
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)
Declare @TotalPercent decimal(5,2)


Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4

INSERT INTO @ClassAcademicYearClassIdTbl (Id) 
Select cayt.Id FROM ClassAcademicYearTerm cayt 
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id		
		 Where ay.Name = @AcademicYear and cayt.IsActive = 1 and cayt.IsDeleted = 0
				AND (IsNULL(@SchoolId, 0) = 0 OR cayt.SchoolId = @SchoolId)

DECLARE StudentActivityTrackerClassCursor cursor FOR SELECT Id FROM @ClassAcademicYearClassIdTbl 										
		OPEN StudentActivityTrackerClassCursor
	FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		WHILE @@FETCH_STATUS = 0		
		BEGIN

		        Select @ClassName = Concat(ISNULL(c.Name,''),' : ',t.Name) From ClassAcademicYearTerm c
				                    JOIN Term t on t.id = c.TermId and t.IsActive = 1
				                    Where c.Id = @ClassId and c.IsActive = 1 and c.IsDeleted = 0
				Select @TeacherId = ISNULL(e.Id,0), @TeacherName = ISNULL(e.Name,'Not Assigned') From Educator e  join EducatorClassEnrolment ec
									on ec.EducatorId = e.id 
									Where ec.ClassAcademicYearTermId = @ClassId and e.IsActive = 1 and e.IsDeleted = 0
				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
					SET @TotalPercent = @ToFocusPercentage + @WIPPercentage + @ProficientPercentage
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
					SET @TotalPercent = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, ClassName, ClassId, TeacherId,TeacherName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @ClassName, @ClassId, @TeacherId,Isnull(@TeacherName,'NA'),
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalPercent,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				Set @TeacherName = null
			FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		END
		
		CLOSE StudentActivityTrackerClassCursor
	DEALLOCATE StudentActivityTrackerClassCursor 


	SELECT * FROM @ActivityTrackerProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressEducatorClassRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressEducatorClassRpt]
GO

CREATE Procedure [dbo].[sp_ActivityTrackerProgressEducatorClassRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
@Class NVARCHAR(25) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearClassIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @ClassId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearClassIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and (IsNull(@Class,'0') = '0' Or cayt.name = @Class) and ((ISNULL(@Term,'') = '' or t.Name = @Term))


--INSERT INTO @StudentActivityTrackerIdTbl (Id) 
--SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

 
	DECLARE StudentActivityTrackerClassCursor cursor FOR SELECT Id FROM @ClassAcademicYearClassIdTbl 										
		OPEN StudentActivityTrackerClassCursor
	
	FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal sg 
									join StudentActivityTracker st on st.id = sg.StudentActivityTrackerId
									Where st.ClassAcademicYearTermId = @ClassId
									AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear,
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerClassCursor INTO @ClassId

		END
		CLOSE StudentActivityTrackerClassCursor
	DEALLOCATE StudentActivityTrackerClassCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerClassProgress (AcademicYear, Term,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	SELECT * FROM @ActivityTrackerClassProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]
GO

CREATE Procedure [dbo].[sp_ActivityTrackerProgressStudentEducatorRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Class NVARCHAR(512) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int, StudentName nvarchar(512))
DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int,AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @SchoolId int
Declare @StudentId int
Declare @StudentName nvarchar(512)

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4

SELECT @SchoolId = SchoolId FROM Educator Where Id = @TeacherId

INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentIdTbl (Id, StudentName)
Select s.id, s.FirstName + ' ' + s.LastName FROM StudentClassEnrolment sce 
		 JOIN Student s ON sce.StudentId = s.Id
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where s.SchoolId = @SchoolId
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)
		   GROUP BY s.id, s.FirstName + ' ' + s.LastName

INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentCursor cursor FOR SELECT Id, StudentName FROM @StudentIdTbl 
	OPEN StudentCursor
	FETCH NEXT FROM StudentCursor INTO @StudentId, @StudentName
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO @ActivityTrackerProgress (Id, AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						EXEC sp_ActivityTrackerProgressTermRpt @StudentId, @AcademicYear, @Term;

			Delete FROM @ActivityTrackerProgress where IsTotal = 0

			UPDATE @ActivityTrackerProgress SET AreaName = @StudentName Where AreaName = 'Total'
				
			FETCH NEXT FROM StudentCursor INTO @StudentId, @StudentName

		END
		CLOSE StudentCursor
	DEALLOCATE StudentCursor 
	   	 

	


	SELECT * FROM @ActivityTrackerProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressTermEducatorRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressTermEducatorRpt]
GO
CREATE Procedure [dbo].[sp_ActivityTrackerProgressTermEducatorRpt]
(
@TeacherId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Class NVARCHAR(512) = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN


DECLARE @StudentIdTbl TABLE(Id int)
DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)
DECLARE @ActivityTrackerClassProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select ece.ClassAcademicYearTermId FROM EducatorClassEnrolment ece 
		 JOIN ClassAcademicYearTerm cayt ON ece.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where ece.EducatorId = @TeacherId 
		   AND ay.Name = @AcademicYear and cayt.Name = @Class and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentActivityTrackerAreaCursor cursor FOR SELECT AreaId FROM StudentActivityTrackerGoal 
										where StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
										Group bY AreaId
	OPEN StudentActivityTrackerAreaCursor
	FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @Term, @AreaId, '',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId

		END
		CLOSE StudentActivityTrackerAreaCursor
	DEALLOCATE StudentActivityTrackerAreaCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, @Term, 0, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	--INSERT INTO @ActivityTrackerClassProgress (AcademicYear, Term, AreaId, AreaName,
	--					ToFocusCount, WIPCount, ProficientCount, TotalCount,
	--								ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
	--					VALUES(@AcademicYear, @Term, 0, 'Total',
	--							@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
	--							@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)

	Select * FROM @ActivityTrackerProgress
	--SELECT * FROM @ActivityTrackerClassProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressTermRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressTermRpt]
GO
CREATE Procedure [dbo].[sp_ActivityTrackerProgressTermRpt]
(
@StudentId int,
@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN



DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int Identity(1,1),AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select sce.ClassAcademicYearTermId FROM StudentClassEnrolment sce 
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where sce.StudentId = @StudentId 
		   AND ay.Name = @AcademicYear and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where StudentId = @StudentId 
										AND ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentActivityTrackerAreaCursor cursor FOR SELECT AreaId FROM StudentActivityTrackerGoal 
										where StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
										Group bY AreaId
	OPEN StudentActivityTrackerAreaCursor
	FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId
		WHILE @@FETCH_STATUS = 0
		BEGIN

				Select @ToFocusCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @NotStartedStatus

				Select @WIPCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @InProgressStatus

				Select @ProficientCount = ISNULL(COUNT(*),0) From StudentActivityTrackerGoal 
							Where AreaId = @AreaId
							AND StudentActivityTrackerId IN (Select Id FROM @StudentActivityTrackerIdTbl)
							AND Status = @CompleteStatus

				SET @TotalCount = @ToFocusCount + @WIPCount + @ProficientCount

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

				INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage)
						VALUES(@AcademicYear, @Term, @AreaId, '',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage)
				
			FETCH NEXT FROM StudentActivityTrackerAreaCursor INTO @AreaId

		END
		CLOSE StudentActivityTrackerAreaCursor
	DEALLOCATE StudentActivityTrackerAreaCursor 
	   	 

	SELECT @ToFocusCount = ISNULL(SUM(ToFocusCount),0), @WIPCount= ISNULL(SUM(WIPCount),0),
				@ProficientCount = ISNULL(SUM(ProficientCount),0), @TotalCount= ISNULL(SUM(TotalCount),0) FROM @ActivityTrackerProgress;

				IF(@TotalCount != 0)
				BEGIN
					SET @ToFocusPercentage = (CAST(@ToFocusCount AS DECIMAL) / @TotalCount) * 100
					SET @WIPPercentage = (CAST(@WIPCount AS DECIMAL)  / @TotalCount) * 100
					SET @ProficientPercentage = (CAST(@ProficientCount AS DECIMAL) / @TotalCount) * 100
				END
				ELSE
				BEGIN
					SET @ToFocusPercentage = 0
					SET @WIPPercentage = 0
					SET @ProficientPercentage = 0
				END

	INSERT INTO @ActivityTrackerProgress (AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						VALUES(@AcademicYear, @Term, 0, 'Total',
								@ToFocusCount, @WIPCount, @ProficientCount, @TotalCount,
								@ToFocusPercentage, @WIPPercentage, @ProficientPercentage, 1)


	SELECT * FROM @ActivityTrackerProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerProgressYearlyRpt]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerProgressYearlyRpt]
GO
CREATE Procedure [dbo].[sp_ActivityTrackerProgressYearlyRpt]
(
@StudentId int,
--@AcademicYear NVARCHAR(25),
--@AcademicYearId int = NULL,
--@TermId int = NULL,
@Term NVARCHAR(25) = NULL
)
as
BEGIN



DECLARE @ClassAcademicYearTermIdTbl TABLE(Id int)
DECLARE @StudentActivityTrackerIdTbl TABLE(Id int)


DECLARE @ActivityTrackerProgress TABLE(Id int,AcademicYear NVARCHAR(25), Term NVARCHAR(25), AreaId int, AreaName NVARCHAR(1024),
						ToFocusCount int, WIPCount int, ProficientCount int, TotalCount int,
									ToFocusPercentage decimal(5,2), WIPPercentage decimal(5,2), ProficientPercentage decimal(5,2), IsTotal bit default 0)

--@StudentActivityTrackerId int,
--@CreatedBy int

--Declare @StudentId int

Declare @AcademicYear NVARCHAR(25)
Declare @AreaId int
Declare @ToFocusCount int
Declare @WIPCount int
Declare @ProficientCount int
Declare @TotalCount int
Declare @ToFocusPercentage decimal(5,2)
Declare @WIPPercentage decimal(5,2)
Declare @ProficientPercentage decimal(5,2)

Declare @NotStartedStatus int
Declare @InProgressStatus int
Declare @CompleteStatus int
Declare @NAStatus int

SET @NotStartedStatus = 1
SET @InProgressStatus = 2
SET @CompleteStatus = 3
SET @NAStatus = 4



INSERT INTO @ClassAcademicYearTermIdTbl (Id) 
Select sce.ClassAcademicYearTermId FROM StudentClassEnrolment sce 
		 JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
		 JOIN AcademicYear ay ON cayt.AcademicYearId = ay.Id
		 JOIN Term t ON cayt.TermId = t.Id
		 Where sce.StudentId = @StudentId 
		   AND ay.Name = @AcademicYear and (ISNULL(@Term,'') = '' or t.Name = @Term)


INSERT INTO @StudentActivityTrackerIdTbl (Id) 
SELECT Id FROM StudentActivityTracker Where StudentId = @StudentId 
										AND ClassAcademicYearTermId IN (Select Id FROM @ClassAcademicYearTermIdTbl)

  -- Insert School Classes Data ---

  --SELECT @StudentId = StudentId From StudentActivityTracker Where Id = @StudentActivityTrackerId


	DECLARE StudentAcademicYearCursor cursor FOR Select Distinct(ay.Name) FROM StudentClassEnrolment sce 
															JOIN ClassAcademicYearTerm cayt ON sce.ClassAcademicYearTermId = cayt.Id
															JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
															Where sce.StudentId = @StudentId
	OPEN StudentAcademicYearCursor
	FETCH NEXT FROM StudentAcademicYearCursor INTO @AcademicYear
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO @ActivityTrackerProgress (Id, AcademicYear, Term, AreaId, AreaName,
						ToFocusCount, WIPCount, ProficientCount, TotalCount,
									ToFocusPercentage, WIPPercentage, ProficientPercentage, IsTotal)
						EXEC sp_ActivityTrackerProgressTermRpt @StudentId, @AcademicYear;

			Delete FROM @ActivityTrackerProgress where IsTotal = 0

				
				
			FETCH NEXT FROM StudentAcademicYearCursor INTO @AcademicYear

		END
		CLOSE StudentAcademicYearCursor
	DEALLOCATE StudentAcademicYearCursor 


	SELECT * FROM @ActivityTrackerProgress
END

GO


IF object_ID(N'[dbo].[sp_ActivityTrackerReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ActivityTrackerReport]
GO
CREATE Procedure [dbo].[sp_ActivityTrackerReport](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
) As
Begin
If ( @ReportType = 'Area') 
	Begin
		Select SG.AcademicYear, SG.AreaId,Count(SG.GoalTaskId) As [Total],
			Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
			From Student_Goal SG
			where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
										 Where SH.StudentId = SG.StudentId  
										 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
										 And SH.SchoolId = @SchoolId
										 And (@ClassId = 0 Or SH.ClassId = @ClassId)
										 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
			And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
			And SG.AcademicYear Is Not Null 
			And (@AcademicYear = '0' Or  SG.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
			And (@TermId = 0 Or SG.TermId = @TermId)
		Group By SG.AcademicYear,SG.AreaId
	End
Else If(@ReportType = 'All')
	Begin
		Select SG.AcademicYear,Count(SG.GoalTaskId) As [Total],
			Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
			From Student_Goal SG
			where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
										 Where SH.StudentId = SG.StudentId  
										 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
										 And SH.SchoolId = @SchoolId
										 And (@ClassId = 0 Or SH.ClassId = @ClassId)
										 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
			And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
			And SG.AcademicYear Is Not Null 
			And (@AcademicYear = '0' Or  SG.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
			And (@TermId = 0 Or SG.TermId = @TermId)
		Group By SG.AcademicYear
	End
End

GO


IF object_ID(N'[dbo].[sp_AreaWiseWeightageReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_AreaWiseWeightageReport]
GO
CREATE Procedure [dbo].[sp_AreaWiseWeightageReport]
(
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
)As
Begin
	Select SG.AreaId,Count(SG.GoalTaskId) As [Total],
	Count(Case When SG.ISCompleted = 1 Then SG.GoalTaskId End) As Completed
	From Student_Goal SG
	where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
								 Where SH.StudentId = SG.StudentId  
								 And (@AcademicYear = '0' Or SH.AcademicYear = @AcademicYear)
								 And SH.SchoolId = @SchoolId
								 And (@ClassId = 0 Or SH.ClassId = @ClassId)
								 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
	And (@StudentId = 0 Or  SG.StudentId = @StudentId)  
	And SG.AcademicYear Is Not Null 
	And (@AcademicYear = '0' Or  SG.AcademicYear = @AcademicYear)
	Group By SG.AreaId
End

GO


IF object_ID(N'[dbo].[sp_BaseLineAssessmentReport]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_BaseLineAssessmentReport]
GO
CREATE Procedure [dbo].[sp_BaseLineAssessmentReport](
	@ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(4000),
	@TermId int = 0,
	@ClassId int = 0,
	@StudentId int = 0
)As
Begin    
	select BA.AcademicYear,Br.Name As ResponseName, count(BA.ResponseId) As [Count],BR.GroupId,BR.DisplayOrder  from BA_Response BR
	join Student_BA_Assessment BA  On  BR.Id = BA.ResponseId
	where (@SchoolId = '0'  Or (Select Count(StudentId) From StudentHistory SH 
								 Where SH.StudentId = BA.StudentId  
								 And (@AcademicYear = '0' Or SH.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
								 And SH.SchoolId = @SchoolId
								 And (@ClassId = 0 Or SH.ClassId = @ClassId)
								 And SH.IsActive = 1 And IsNull(SH.IsDeleted,0) = 0) > 0)
	And (@StudentId = 0 Or  BA.StudentId = @StudentId)  
	And BA.AcademicYear Is Not Null 
	And (@AcademicYear = '0' Or  BA.AcademicYear In (SELECT value  FROM STRING_SPLIT(@AcademicYear, ',')))
	And IsNull(BA.TermId,0) > 0
	Group By BA.AcademicYear, BR.Name,BR.GroupId,BR.DisplayOrder
	Order By BA.AcademicYear,BR.GroupId,BR.DisplayOrder

End

GO


IF object_ID(N'[dbo].[sp_CheckAadharDuplicate]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_CheckAadharDuplicate]
GO

Create Procedure [dbo].[sp_CheckAadharDuplicate]
(
    @Aadhar nvarchar(1024),
	@SchoolId int = null
)
AS
BEGIN   
      IF Exists (Select 1 from Student where Aadhar = @Aadhar and (ISNULL(@SchoolId,'') = '' OR SchoolId = @SchoolId) )
	    Begin
		Return 1
		End
	  Else If Exists(Select 1 from Family where AadharNumber = @Aadhar)
	    Begin
		Return 1
		End
	  Else IF Exists(Select 1 from Educator where Aadhar = @Aadhar and (ISNULL(@SchoolId,'') = '' OR SchoolId = @SchoolId))
	    Begin
		Return 1
		End
	  Else
	    Return 0
END

GO


IF object_ID(N'[dbo].[sp_ChnageTermOfStudentsForClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_ChnageTermOfStudentsForClass]
GO
CREATE Procedure [dbo].[sp_ChnageTermOfStudentsForClass]
(

@CurrentClassAcademicYearTermId int,
@NextClassAcademicYearTermId int,
@CreatedBy int  
)
as
BEGIN

Declare @StudentId int
Declare @StudentClassEnrolmentId int
Declare @Name varchar(512)
Declare @NiepidClassId int

Declare @TermId int
DECLARE @IdTable TABLE(Id int);
  -- Insert School Classes Data ---

	DECLARE StudentClassEnrolmentCursor cursor FOR SELECT sce.Id, StudentId  FROM StudentClassEnrolment sce
													JOIN Student s on s.Id = sce.StudentId
													Where sce.ClassAcademicYearTermId = @CurrentClassAcademicYearTermId AND sce.IsCurrentActive = 1 AND
														s.IsActive = 1 AND s.IsDeleted = 0
													
	OPEN StudentClassEnrolmentCursor
	FETCH NEXT FROM StudentClassEnrolmentCursor INTO @StudentClassEnrolmentId, @StudentId
		WHILE @@FETCH_STATUS = 0
		BEGIN

			INSERT INTO StudentClassEnrolment(StudentId, ClassAcademicYearTermId,IsCurrentActive, 
							CreatedBy, CreatedDate, UpdatedBy,UpdatedDate, IsDeleted)
					Values(@StudentId, @NextClassAcademicYearTermId, 1, @CreatedBy, GETDATE(),@CreatedBy, GETDATE(),0)

			UPDATE StudentClassEnrolment set IsCurrentActive = 0 where Id = @StudentClassEnrolmentId
				
		FETCH NEXT FROM StudentClassEnrolmentCursor INTO @StudentClassEnrolmentId, @StudentId

		END
		CLOSE StudentClassEnrolmentCursor
	DEALLOCATE StudentClassEnrolmentCursor 
	   	 

END

GO


IF object_ID(N'[dbo].[sp_DashBoardStaffRpts]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DashBoardStaffRpts]
GO
CREATE Procedure [dbo].[sp_DashBoardStaffRpts](
    @ReportType nvarchar(25),
	@SchoolId int = 0,
	@AcademicYear nvarchar(25),	
	@StateId int = 0,
	@SchoolIds varchar(3000) null,
	@GenderId int = 0,
	@ClassIds varchar(2000) null,
	@ReportGroup varchar(15)
)As
Begin
   If(@ReportGroup = 'staff')
     Begin
	WITH Teachers(TeacherId,Gender,Experience,Education)
			As(
				Select				    
					distinct E.Id As TeacherId,
					Case 
						When E.GenderId = 1 Then 'Male'
						When E.GenderId = 2 Then 'Female'
					    Else 'Transgender'
					End As Gender,
					Case When IsNull(E.Experience,0) < 2 Then 'Fresher'
					     When IsNull(E.Experience,0) between 2 and 5 Then '2 to 5 years'
					     When IsNull(E.Experience,0) between 5 and 10 Then '5 to 10 years'
						 Else '10 years and above'
					End Experience,
					Q.[Name] As Education
				From Educator  E
				left join school sh on E.SchoolId = sh.Id and sh.IsActive = 1 and sh.IsDeleted = 0
				Left Join Qualification_LookUp Q On E.Qualification = Q.Id And E.Qualification Is Not Null
				--Left join (select EducatorId,ClassId,SchoolId from (select ec.EducatorId,ct.Id as ClassID,ct.SchoolId, RANK() OVER (PARTITION BY AcademicYearId ORDER BY TermId) RankId 
				--	from ClassAcademicYearTerm ct 
				--	inner join EducatorClassEnrolment ec on ec.ClassAcademicYearTermId = ct.Id
				--	and IsNull(ct.IsDeleted, 0) = 0) T 
				--	where T.RankId = 1 )ct on ct.EducatorId = E.Id and ct.SchoolId = E.SchoolId

				JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
				JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
				JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0

				Where (Isnull(@SchoolIds,'0') = '0' OR E.SchoolId in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ',')))
				AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
				And(isNull(@GenderId,0) = 0 or E.GenderId = @GenderId)
				And E.IsActive = 1 And IsNull(E.IsDeleted,0) = 0
				And (@StateId = 0 or sh.StateId = @StateId)
				--and (isnull(@ClassIds, '0') =  '0' OR ct.classid in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
				and (isnull(@ClassIds, '0') =  '0' OR cayt.Id in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
			)
			Select 			   
				Case When @ReportType = 'StaffByGender' Then Gender
					 When @ReportType = 'ExperienceStaff' Then Experience
					 When @ReportType = 'StaffRptEducation' Then Education
				End [Label],
				Count(distinct TeacherId) [Count]
			From Teachers
			Group By 
					Case When @ReportType = 'StaffByGender' Then Gender
						 When @ReportType = 'ExperienceStaff' Then Experience
						 When @ReportType = 'StaffRptEducation' Then Education
					End	
			Order by [Count] desc
	 End
   Else
     Begin
	 WITH Teachers(TeacherId,Gender,Experience,Education)
			As(
				Select				    
					distinct E.Id As TeacherId,
					Case 
						When E.GenderId = 1 Then 'Male'
						When E.GenderId = 2 Then 'Female'
					    Else 'Transgender'
					End As Gender,
					Case When IsNull(E.Experience,0) < 2 Then 'Fresher'
					     When IsNull(E.Experience,0) between 2 and 5 Then '2 to 5 years'
					     When IsNull(E.Experience,0) between 5 and 10 Then '5 to 10 years'
						 Else '10 years and above'
					End Experience,
					Q.[Name] As Education
				From Educator  E
				left join school sh on E.SchoolId = sh.Id and sh.IsActive = 1 and sh.IsDeleted = 0
				Left Join Qualification_LookUp Q On E.Qualification = Q.Id And E.Qualification Is Not Null
				--inner join ClassAcademicYearTerm cay on cay.SchoolId = sh.id 
				--left join Class_Teacher_Mapping ct on ct.classid = cay.id

				JOIN EducatorClassEnrolment ece on e.Id = ece.EducatorId
				JOIN ClassAcademicYearTerm cayt on cayt.Id = ece.ClassAcademicYearTermId
									AND cayt.IsActive = 1 
									AND cayt.IsDeleted = 0
				JOIN AcademicYear ay on cayt.AcademicYearId = ay.Id
									 AND ay.IsActive = 1 
									AND ay.IsDeleted = 0

				Where (Isnull(@SchoolIds,'0') = '0' OR E.SchoolId in (SELECT cast(value as int)  FROM STRING_SPLIT(@SchoolIds, ',')))
				AND (ISNULL(@AcademicYear, '0') = '0' OR ay.Name = @AcademicYear)
				And(isNull(@GenderId,0) = 0 or E.GenderId = @GenderId)
				And E.IsActive = 1 And IsNull(E.IsDeleted,0) = 0
				And (@StateId = 0 or sh.StateId = @StateId)
				and (isnull(@ClassIds, '0') =  '0' OR cayt.NiepidClassId in (SELECT cast(value as int)  FROM STRING_SPLIT(@ClassIds, ',')))
			)
			Select 			   
				Case When @ReportType = 'StaffByGender' Then Gender
					 When @ReportType = 'ExperienceStaff' Then Experience
					 When @ReportType = 'StaffRptEducation' Then Education
				End [Label],
				Count(distinct TeacherId) [Count]
			From Teachers
			Group By 
					Case When @ReportType = 'StaffByGender' Then Gender
						 When @ReportType = 'ExperienceStaff' Then Experience
						 When @ReportType = 'StaffRptEducation' Then Education
					End	
			Order by [Count] desc
	 End
End

GO


IF object_ID(N'[dbo].[sp_DeleteAcademicYearClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteAcademicYearClass]
GO
CREATE Procedure [dbo].[sp_DeleteAcademicYearClass]
(
@Id int,
@DeletedBy INT = NULL
)
as
Begin

DECLARE @SchoolId INT;
    DECLARE @AcademicYearId INT;
    DECLARE @Name VARCHAR(512);

    SELECT @SchoolId = SchoolId, @AcademicYearId = AcademicYearId, @Name = Name 
    FROM ClassAcademicYearTerm 
    WHERE Id = @Id;

    -- Delete class for other terms
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE ClassAcademicYearTerm 
        SET 
            IsDeleted = 1, 
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            SchoolId = @SchoolId 
            AND AcademicYearId = @AcademicYearId 
            AND IsDeleted = 0 
            AND Name = @Name;
    END
    ELSE
    BEGIN
        UPDATE ClassAcademicYearTerm 
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            SchoolId = @SchoolId 
            AND AcademicYearId = @AcademicYearId 
            AND IsDeleted = 0 
            AND Name = @Name;
    END

    -- Delete class
    --IF @DeletedBy IS NOT NULL
    --BEGIN
    --    UPDATE ClassAcademicYearTerm 
    --    SET 
    --        IsDeleted = 1, 
    --        UpdatedBy = @DeletedBy,
    --        UpdatedDate = GETDATE()
    --    WHERE 
    --        Id = @Id;
    --END
    --ELSE
    --BEGIN
    --    UPDATE ClassAcademicYearTerm 
    --    SET 
    --        IsDeleted = 1, 
    --        UpdatedDate = GETDATE()
    --    WHERE 
    --        Id = @Id;
    --END
    
    SELECT @Id;

--Declare @SchoolId int
--Declare @AcademicYearId int
--Declare @Name varchar(512)


--SELECT @SchoolId = SchoolId, @AcademicYearId = AcademicYearId, @Name = Name From ClassAcademicYearTerm where Id = @Id;

--	-- Delete class for other terms
--	UPDATE ClassAcademicYearTerm SET 
--			IsDeleted = 1, 
--			--UpdatedBy = @UpdatedBy,
--			UpdatedDate = GETDATE()
--					WHERE SchoolId = @SchoolId AND AcademicYearId = @AcademicYearId AND
--							--TermId = @TermId AND
--							IsDeleted = 0 AND
--							Name = @Name

--	-- Delete class
--    update ClassAcademicYearTerm set
--    IsDeleted = 1, 
--   -- UpdatedBy = @UpdatedBy,
--    UpdatedDate = GETDATE()
--    where Id = @Id;
--    select @Id;





 End

GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerDocumentById]
GO
CREATE Procedure [dbo].[sp_DeleteActivityTrackerDocumentById](
 @Id int
)
As
Begin
	Update StudentActivityTracker_Documents Set IsActive = 0 Where Id= @Id;
	Select @Id;
End

GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerFeedbacks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerFeedbacks]
GO

Create Procedure [dbo].[sp_DeleteActivityTrackerFeedbacks](
	@TrackerId int
)As
Begin
	Delete From StudentActivityTRacker_Feedback Where TrackerId = @TrackerId;
End

GO


IF object_ID(N'[dbo].[sp_DeleteActivityTrackerShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteActivityTrackerShortTermGoal]
GO

Create Procedure [dbo].[sp_DeleteActivityTrackerShortTermGoal](
	@TrackerId int
)As
Begin
	Delete From StudentActivityTracker_ShortTermGoals Where TrackerId = @TrackerId;
End

GO


IF object_ID(N'[dbo].[sp_DeleteArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteArea]
GO
CREATE Procedure [dbo].[sp_DeleteArea]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update Area Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteBAStudentAssessment]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteBAStudentAssessment]
GO
CREATE Procedure [dbo].[sp_DeleteBAStudentAssessment]
(
	@Id int,
	@AcademicYear nvarchar(20),
	@TermId int
)
AS 
BEGIN
	DELETE FROM Student_BA_Assessment 
			WHERE StudentId = @Id And 
			      AcademicYear = @AcademicYear And 
				  TermId = @TermId;
END

GO


IF object_ID(N'[dbo].[sp_DeleteCity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteCity]
GO


-- Create Stored Procedure for Deleting City
CREATE PROCEDURE [dbo].[sp_DeleteCity]
(
    @Id int
)
AS
BEGIN
    -- Mark the City as Deleted
    UPDATE City_LookUp 
    SET IsDeleted = 1 
    WHERE Id = @Id;
    
    SELECT @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteClass]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteClass]
GO

CREATE PROCEDURE [dbo].[sp_DeleteClass]
(
    @Id INT,
    @DeletedBy INT = NULL -- New optional parameter
)
AS
BEGIN
    IF @DeletedBy IS NOT NULL
    BEGIN
        UPDATE Class
        SET 
            IsDeleted = 1,
            UpdatedBy = @DeletedBy,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END
    ELSE
    BEGIN
        UPDATE Class
        SET 
            IsDeleted = 1,
            UpdatedDate = GETDATE()
        WHERE 
            Id = @Id;
    END

    SELECT @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteComorbidCondition]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteComorbidCondition]
GO
CReate Procedure [dbo].[sp_DeleteComorbidCondition]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update ComorbidConditions Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteComplianceDocumentById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteComplianceDocumentById]
GO
Create Procedure [dbo].[sp_DeleteComplianceDocumentById]
(
	@Id int
)
As
Begin
	Update School_Compliance_Documents Set IsActive = 0 Where Id = @Id;
	Select @Id;
End

GO


IF object_ID(N'[dbo].[sp_DeleteDisabilitySeverity]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteDisabilitySeverity]
GO
CReate Procedure [dbo].[sp_DeleteDisabilitySeverity]
(
@Id int
)
as

BEGIN
  -- Delete User Data ---
	 Update DisabilitySeverity Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteDisabilityType]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteDisabilityType]
GO
CREATE Procedure [dbo].[sp_DeleteDisabilityType]
(
@Id int
)
as

BEGIN
	 Update DisabilityType Set IsDeleted = 1 Where Id = @Id
	 Select @Id;
END

GO


IF object_ID(N'[dbo].[sp_DeleteGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteGoalTasks]
GO
Create Procedure [dbo].[sp_DeleteGoalTasks]
(
@Id int
)
AS
BEGIN
    Update GoalTask Set IsDeleted = 1 Where Id = @Id

	Select @Id

END

GO


IF object_ID(N'[dbo].[sp_DeleteLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteLongTermGoal]
GO
CREATE Procedure [dbo].[sp_DeleteLongTermGoal]  
(  
    @Id int  
)  
AS  
BEGIN  
    Update LongTermGoal Set IsDeleted = 1 Where Id = @Id  
	Update LongTermGoal_Area_Mapping Set IsDeleted = 1 Where LongTermGoalId = @Id
 SELECT @Id;  
END

GO


IF object_ID(N'[dbo].[sp_DeleteLongTermGoalArea_Map]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteLongTermGoalArea_Map]
GO
CREATE Procedure [dbo].[sp_DeleteLongTermGoalArea_Map]  
(  
    @Id int  
)  
AS  
BEGIN  
	Delete from LongTermGoal_Area_Mapping Where LongTermGoalId = @Id
 SELECT @Id;  
END

GO


IF object_ID(N'[dbo].[sp_DeleteShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteShortTermGoal]
GO
CREATE Procedure [dbo].[sp_DeleteShortTermGoal]  
(  
    @Id int  
)  
AS  
BEGIN  
    Update ShortTermGoal Set IsDeleted = 1 Where Id = @Id  
  Select @Id  
END

GO


IF object_ID(N'[dbo].[sp_GetAreaById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetAreaById]
GO

CREATE Procedure [dbo].[sp_GetAreaById]
(
    @Id int
)
AS
BEGIN
    SELECT * 
    FROM 
        Area
    WHERE 
        Id = @Id;
END

GO


IF object_ID(N'[dbo].[sp_GetGoalTasks_POC]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasks_POC]
GO

Create Procedure [dbo].[sp_GetGoalTasks_POC]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'DisplayOrder', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
    SELECT 
	 COUNT(*) OVER() AS TotalRecords,
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.DisplayOrder,
	g.IsActive,
	g.CreatedBy,
	g.CreatedDate,
	g.UpdatedBy,
	g.UpdatedDate,
	g.IsDeleted,
	l.Id as LongTermGoalId,
	s.Id as ShortTermGoalId,
	g.AreaId,
	g.ShortTermGoalId as ShortTermId,
	l.Name as LongTermGoalName,
	s.Name as ShortTermGoalName,
	g.Name_Hi,
	g.Name_Mr
    FROM 
        GoalTask g
		Left Join LongTermGoal l on g.LongTermGoalId = l.Id
		Left Join ShortTermGoal s on g.ShortTermGoalId = s.Id
	Where IsNull(g.IsDeleted, 0) = 0   And 
	      IsNull(g.IsActive, 1) = @Status And
		  IsNull(l.IsDeleted, 0) = 0   And 
	      IsNull(l.IsActive, 1) = 1 And
		  IsNull(s.IsDeleted, 0) = 0   And 
	      IsNull(s.IsActive, 1) = 1 And
		 ( @Filter is null or Lower(g.Name) Like '%'+lower(@Filter)+'%'
		  or  Lower(s.Name) Like '%'+lower(@Filter)+'%' )
		  --  or  Lower(l.Name) Like '%'+lower(@Filter)+'%' )
		
		ORDER BY
 	    CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN g.Id END,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN g.Id END desc,
		 CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN g.DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN g.DisplayOrder END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN g.Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN g.Name END desc,
		CASE WHEN @SortBy = 'ShortTermGoal' and @SortDirection = 'asc' THEN s.Name END,
		CASE WHEN @SortBy = 'ShortTermGoal' and @SortDirection = 'desc' THEN s.Name END desc,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'asc' THEN l.Name END,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'desc' THEN l.Name END desc
		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END

GO


IF object_ID(N'[dbo].[sp_GetGoalTasksWithSTGLTG_POC]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasksWithSTGLTG_POC]
GO
Create Procedure [dbo].[sp_GetGoalTasksWithSTGLTG_POC]

AS
BEGIN
SET NOCOUNT ON;

    SELECT 
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.DisplayOrder,
	g.IsActive,
	g.CreatedBy,
	g.CreatedDate,
	g.UpdatedBy,
	g.UpdatedDate,
	g.IsDeleted,
	l.Id as LongTermGoalId,
	s.Id as ShortTermGoalId,
	g.ShortTermGoalId as ShortTermId,
	l.Name as LongTermGoalName,
	s.Name as ShortTermGoalName,
	a.Id as AreaId,
	a.Name as AreaName,
	g.Name_Hi,
	g.Name_Mr

    FROM 
        GoalTask g
		Left Join LongTermGoal l on g.LongTermGoalId = l.Id
		Left Join ShortTermGoal s on g.ShortTermGoalId = s.Id
		Left Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Left Join Area a on la.AreaId = a.Id
	Where IsNull(g.IsDeleted, 0) = 0   And 
	      IsNull(g.IsActive, 1) = 1 And
		  IsNull(l.IsDeleted, 0) = 0   And 
	      IsNull(l.IsActive, 1) = 1 And
		  IsNull(s.IsDeleted, 0) = 0   And 
	      IsNull(s.IsActive, 1) = 1 And
		   IsNull(a.IsDeleted, 0) = 0   And 
	      IsNull(a.IsActive, 1) = 1 
	
		ORDER BY g.DisplayOrder

END

GO


IF object_ID(N'[dbo].[sp_GetSelections]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetSelections]
GO

--exec sp_GetSelections 'Class',8
CREATE Procedure [dbo].[sp_GetSelections]
(
@SelectionType varchar(100) null,
@SelectionId int
)

as
BEGIN
Declare @SelectionTable Table
(
Id int,
Name varchar(512),
Field varchar(512)
)
Declare @condition varchar(1000)

if(@SelectionType = 'Country')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select c.Id, c.Name, '' as Field from Country_LookUp c Where c.IsActive = 1 and IsNULL(c.IsDeleted, 0) = 0
End

if(@SelectionType = 'State')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from State_LookUp s 
join Country_LookUp c on s.CountryId = c.Id
Where s.IsActive = 1 and s.CountryId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'City')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from City_LookUp s 
join State_LookUp c on s.StateId = c.Id
Where s.IsActive = 1 and s.StateId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'District')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from District_LookUp s 
join City_LookUp c on s.CityId = c.Id
Where s.IsActive = 1 and s.CityId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Taluk')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, c.Name Field from Taluk_LookUp s 
join District_LookUp c on s.DistrictId = c.Id
Where s.IsActive = 1 and s.DistrictId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Class')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.ClassName Name, ' ' as Field from Class s 
Where s.IsActive = 1 and s.SchoolId = @SelectionId and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Educator')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Educator s 
Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0 --and s.SchoolId = @SelectionId
End

if(@SelectionType = 'Qualification')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Qualification_LookUp s 
Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0 --and s.SchoolId = @SelectionId
End

if(@SelectionType = 'Affiliations')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Affiliation_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Certifications')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Certification_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Facilities')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Facilities_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Grants')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Grants_LookUp s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End

if(@SelectionType = 'Schools')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, '' as Field from School s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
End

--if(@SelectionType = 'Class')
--Begin 
--Insert into @SelectionTable (Id, Name, Field)
--Select s.Id, s.ClassName, '' as Field from Class s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
--End
if(@SelectionType = 'Therapy')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.TherapyName, '' as Field from Therapy_LookUp s Where s.IsActive = 1 and IsNULL(s.IsDeleted, 0) = 0
End
if(@SelectionType = 'Area')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from Area s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End	
if(@SelectionType = 'LongTerm')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from LongTermGoal s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0
End	
if(@SelectionType = 'ShortTerm')
Begin 
Insert into @SelectionTable (Id, Name, Field)
Select s.Id, s.Name, ' ' as Field from ShortTermGoal s 
Where s.IsActive = 1  and IsNULL(s.IsDeleted, 0) = 0 and s.LongTermGoalId = @SelectionId
End	

	Select Id,Name,Field from @SelectionTable 
    ORDER BY Name asc

END

GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalWithLongTermsById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalWithLongTermsById]
GO

Create Procedure [dbo].[sp_GetShortTermGoalWithLongTermsById]
(
@Id int
)
AS
BEGIN
    SELECT 
	s.Id,
	s.Name,
	s.Description,
	s.MultiLanguageStr,
	s.DisplayOrder,
	s.IsActive,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate,
	s.IsDeleted,
	l.Name as LongTermGoalName

    FROM 
        ShortTermGoal s
		Join LongTermGoal l on s.LongTermGoalId = l.Id
		Where l.Id = @Id
END

GO


IF object_ID(N'[dbo].[sp_LongTermGoal_Area_Mapping]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_LongTermGoal_Area_Mapping]
GO
CREATE procedure [dbo].[sp_LongTermGoal_Area_Mapping]
(
@AreaId int,
@LongTermId int
)
as
begin
 --SELECT value into #temp1 FROM STRING_SPLIT(@AreaIds, ',');  
  Select * into #temp1 from LongTermGoal Where Id = @LongTermId
  Insert Into LongtermGoal_Area_Mapping(LongTermGoalId,AreaId,DisplayOrder,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)  
  Select   
  @LongTermId,  
  @AreaId,  
  DisplayOrder,  
  CreatedBy,  
  GETDATE(),  
  CreatedBy,  
  GETDATE(),  
  0  
  From #temp1  

  Select @LongTermId
end

GO


IF object_ID(N'[dbo].[RTF2Text]') IS NOT NULL 
           DROP FUNCTION [dbo].[RTF2Text]
GO
CREATE FUNCTION [dbo].[RTF2Text]
(
    @rtf nvarchar(max)
)
RETURNS nvarchar(max)
AS
BEGIN
    DECLARE @Pos1 int;
    DECLARE @Pos2 int;
    DECLARE @hex varchar(316);
    DECLARE @Stage table
    (
        [Char] char(1),
        [Pos] int
    );

    INSERT @Stage
        (
           [Char]
         , [Pos]
        )
    SELECT SUBSTRING(@rtf, [Number], 1)
         , [Number]
      FROM [master]..[spt_values]
     WHERE ([Type] = 'p')
       AND (SUBSTRING(@rtf, Number, 1) IN ('{', '}'));

    SELECT @Pos1 = MIN([Pos])
         , @Pos2 = MAX([Pos])
      FROM @Stage;

    DELETE
      FROM @Stage
     WHERE ([Pos] IN (@Pos1, @Pos2));

    WHILE (1 = 1)
        BEGIN
            SELECT TOP 1 @Pos1 = s1.[Pos]
                 , @Pos2 = s2.[Pos]
              FROM @Stage s1
                INNER JOIN @Stage s2 ON s2.[Pos] > s1.[Pos]
             WHERE (s1.[Char] = '{')
               AND (s2.[Char] = '}')
            ORDER BY s2.[Pos] - s1.[Pos];

            IF @@ROWCOUNT = 0
                BREAK

            DELETE
              FROM @Stage
             WHERE ([Pos] IN (@Pos1, @Pos2));

            UPDATE @Stage
               SET [Pos] = [Pos] - @Pos2 + @Pos1 - 1
             WHERE ([Pos] > @Pos2);

            SET @rtf = STUFF(@rtf, @Pos1, @Pos2 - @Pos1 + 1, '');
        END

    SET @rtf = REPLACE(@rtf, '\pard', '');
    SET @rtf = REPLACE(@rtf, '\par', '');
    SET @rtf = STUFF(@rtf, 1, CHARINDEX(' ', @rtf), '');

    WHILE (Right(@rtf, 1) IN (' ', CHAR(13), CHAR(10), '}'))
      BEGIN
        SELECT @rtf = SUBSTRING(@rtf, 1, (LEN(@rtf + 'x') - 2));
        IF LEN(@rtf) = 0 BREAK
      END
    
    SET @Pos1 = CHARINDEX('\''', @rtf);

    WHILE @Pos1 > 0
        BEGIN
            IF @Pos1 > 0
                BEGIN
                    SET @hex = '0x' + SUBSTRING(@rtf, @Pos1 + 2, 2);
                    SET @rtf = REPLACE(@rtf, SUBSTRING(@rtf, @Pos1, 4),
CHAR(CONVERT(int, CONVERT (binary(1), @hex,1))));
                    SET @Pos1 = CHARINDEX('\''', @rtf);
                END
        END

    SET @rtf = @rtf + ' ';

    SET @Pos1 = PATINDEX('%\%[0123456789][\ ]%', @rtf);

    WHILE @Pos1 > 0
        BEGIN
            SET @Pos2 = CHARINDEX(' ', @rtf, @Pos1 + 1);

            IF @Pos2 < @Pos1
                SET @Pos2 = CHARINDEX('\', @rtf, @Pos1 + 1);

            IF @Pos2 < @Pos1
                BEGIN
                    SET @rtf = SUBSTRING(@rtf, 1, @Pos1 - 1);
                    SET @Pos1 = 0;
                END
            ELSE
                BEGIN
                    SET @rtf = STUFF(@rtf, @Pos1, @Pos2 - @Pos1 + 1, '');
                    SET @Pos1 = PATINDEX('%\%[0123456789][\ ]%', @rtf);
                END
        END

    IF RIGHT(@rtf, 1) = ' '
        SET @rtf = SUBSTRING(@rtf, 1, LEN(@rtf) -1);

    RETURN @rtf;
END
GO


IF object_ID(N'[dbo].[RTF2TXT]') IS NOT NULL 
           DROP FUNCTION [dbo].[RTF2TXT]
GO

CREATE FUNCTION RTF2TXT
(@In NVARCHAR(MAX))
RETURNS NVARCHAR(MAX)
AS
BEGIN
	If isnull(@In,'') = '' return ''
	If @In not like '{\rtf%' return @In
	Declare @Len int
	Declare @Loc int = 1
	Declare @Char char(1) = ''
	Declare @PrevChar char(1) = ''
	Declare @NextChar char(1) = ''
	Declare @InMarkup int = 0
	Declare @InBrackets int = -1
	Declare @Out varchar(max) = ''

		Set @Len = len(@In)
		While @Loc < @Len begin
			Set @PrevChar = @Char
			Set @Char = SUBSTRING(@In, @Loc, 1)
			If @Loc < @Len set @NextChar = SUBSTRING(@In, @Loc + 1, 1) else set @NextChar = ''
			Set @Loc = @Loc + 1
			If @Char = '{' and @PrevChar != '\' begin
				Set @InBrackets = @InBrackets + 1
				Continue
			End
			If @Char = '}' and @PrevChar != '\' begin
				Set @InBrackets = @InBrackets - 1
				Continue
			End
			If @Char = '\' and @PrevChar != '\' and @NextChar not in ('\','{','}','~','-','_') begin
				Set @InMarkup = 1
				continue
			End
			If @Char = ' ' or @Char = char(13) begin
				Set @InMarkup = 0
			
			End
			If @InMarkup > 0 or @InBrackets > 0 continue
		
			Set @Out = @Out + @Char

		End

	Set @Out = replace(@Out, '\\', '\')
	Set @Out = replace(@Out, '\{', '{')
	Set @Out = replace(@Out, '\}', '}')
	Set @Out = replace(@Out, '\~', ' ')
	Set @Out = replace(@Out, '\-', '-')
	Set @Out = replace(@Out, '\_', '-')

	WHILE ASCII(@Out) < 33
	BEGIN
	set @Out = substring(@Out,2,len(@Out))
	END

	set @Out = reverse(@Out)

	WHILE ASCII(@Out) < 33
	BEGIN
	set @Out = substring(@Out,2,len(@Out))
	END

	set @Out = reverse(@Out)

	RETURN LTRIM(RTRIM(@Out))
End
GO

