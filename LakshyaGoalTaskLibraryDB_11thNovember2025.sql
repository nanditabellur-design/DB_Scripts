

IF object_ID(N'[dbo].[sp_UpdateShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateShortTermGoal]
GO
CREATE Procedure [dbo].[sp_UpdateShortTermGoal]  
(  
 @Id int,  
 @LongTermGoalId int = NULL,  
 @Name nvarchar(512),  
 @Description nvarchar(max) =  NULL,  
 @MultiLanguageStr nvarchar(max)  = NULL,
 @MultiLanguageJsonStr nvarchar(max)  = NULL,
 @ExternalUrl nvarchar(512)  = NULL,  
 @FlashCardUrl nvarchar(512) =  NULL,  
 @DisplayOrder decimal(18,2),  
 @IsActive bit,  
 @UpdatedBy int,  
 @UpdatedDate datetime,  
 @CreatedBy int,  
 @CreatedDate datetime  
)  
as  
BEGIN  
Declare @AreaId int

Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping where LongTermGoalId = @LongTermGoalId

  UPDATE ShortTermGoal  
  SET LongTermGoalId = ISNULL(@LongTermGoalId, LongTermGoalId),  
  Name = ISNULL(@Name, LongTermGoalId),  
  Description = ISNULL(@Description, Description),  
  MultiLanguageStr = ISNULL(@MultiLanguageStr, MultiLanguageStr),  
  MultiLanguageJsonStr = ISNULL(@MultiLanguageJsonStr, MultiLanguageJsonStr),  
  ExternalUrl = ISNULL(@ExternalUrl, ExternalUrl),  
  FlashCardUrl = ISNULL(@FlashCardUrl, FlashCardUrl),  
  AreaId = ISNULL(@AreaId, AreaId),  
  DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),  
  IsActive = ISNULL(@IsActive, IsActive),  
  UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),  
  UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)  
 WHERE Id = @Id  
 Select @Id  
END
GO


IF object_ID(N'[dbo].[sp_UpdateLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateLongTermGoal]
GO
CREATE Procedure [dbo].[sp_UpdateLongTermGoal]
(
	@Id int,
	@Name nvarchar(512)  = NULL,
	--@Description nvarchar(max)  = NULL,
	--@MultiLanguageStr nvarchar(max)  = NULL,
	@MultilanguageJsonStr nvarchar(max),
	@DisplayOrder decimal(18,2)  = NULL,
	@IsActive bit  = NULL,
	@CreatedBy int,	
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime,
	@AreaIds nvarchar(512)
)
as
BEGIN
	 UPDATE LongTermGoal
		SET Name = ISNULL(@Name, @Name),
		--Description = ISNULL(@Description, Description),
		--MultiLanguageStr = ISNULL(@MultiLanguageStr, MultiLanguageStr),
		MultilanguageJsonStr = ISNULL(@MultilanguageJsonStr, MultilanguageJsonStr),
		DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
		IsActive = ISNULL(@IsActive, IsActive),
		UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
		UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	 WHERE Id = @Id

	 DELETE FROM LongtermGoal_Area_Mapping
	 WHERE LongTermGoalId = @Id;

	 SELECT value into #temp1 FROM STRING_SPLIT(@AreaIds, ',');
	 Insert Into LongtermGoal_Area_Mapping(LongTermGoalId,AreaId,DisplayOrder,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)
	 Select 
	 @Id,
	 value,
	 @DisplayOrder,
	 @UpdatedBy,
	 GETDATE(),
	 @UpdatedBy,
	 GETDATE(),
	 0
	 From #temp1;

	 SELECT @Id
END
GO


IF object_ID(N'[dbo].[sp_UpdateGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateGoalTasks]
GO
CREATE Procedure [dbo].[sp_UpdateGoalTasks]  
(  
@Id int,  
@ShortTermGoalId int = NULL,  
@Name nvarchar(512) = NULL,  
@Description nvarchar(max) = NULL,  
@MultiLanguageStr nvarchar(max) = NULL, 
@MultilanguageJsonStr nvarchar(max) = NULL, 
@DisplayOrder decimal(18,2) = NULL,  
@NiepidClassId int,  
@IsActive bit = NULL,  
@CreatedBy int = NULL,  
@CreatedDate datetime = NULL,  
@UpdatedBy int,  
@UpdatedDate datetime  
)  
AS  
BEGIN  

Declare @LongTermId int, @AreaId int
Select Top 1 @LongTermId = LongTermGoalId from  ShortTermGoal Where Id = @ShortTermGoalId
Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping Where LongTermGoalId = @LongTermId

    Update GoalTask Set   
 Name = ISNULL(@Name,Name),  
 Description = ISNULL(@Description,Description),  
 MultiLanguageStr = ISNULL(@MultiLanguageStr,MultiLanguageStr),  
 MultilanguageJsonStr = ISNULL(@MultilanguageJsonStr,MultilanguageJsonStr),  
 DisplayOrder = ISNULL(@DisplayOrder,DisplayOrder),  
 IsActive = ISNULL(@IsActive,IsActive),  
 UpdatedBy = @UpdatedBy,  
 UpdatedDate = GETDATE(),  
 LongTermGoalId = @LongTermId,
 ShortTermGoalId = ISNULL(@ShortTermGoalId,ShortTermGoalId),
 AreaId = @AreaId,
 NiepidClassId =@NiepidClassId
 Where Id = @Id  
  
 Select @Id  
  
END
GO


IF object_ID(N'[dbo].[sp_UpdateArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_UpdateArea]
GO
CREATE Procedure [dbo].[sp_UpdateArea]
(
	@Id int,
	@Name nvarchar(512) = NULL,
	@DisplayOrder  decimal(18,2) = NULL,
	@MultilanguageJsonStr nvarchar(max) = NULL,
	@IsActive bit = NULL,
	@CreatedBy int = NULL,
	@CreatedDate datetime = NULL,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
  -- Update School Data ---
	 Update Area Set
	Name= ISNULL(@Name, Name),
	MultilanguageJsonStr= ISNULL(@MultilanguageJsonStr, MultilanguageJsonStr),
	DisplayOrder = ISNULL(@DisplayOrder, DisplayOrder),
	IsActive = ISNULL(@IsActive,IsActive),
	UpdatedBy = ISNULL(@UpdatedBy, UpdatedBy),
	UpdatedDate = ISNULL(@UpdatedDate, UpdatedDate)
	Where Id = @Id

	Select @Id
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


IF object_ID(N'[dbo].[sp_InsertShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertShortTermGoal]
GO
CREATE Procedure [dbo].[sp_InsertShortTermGoal]  
(  
@Id int,  
@LongTermGoalId int,  
@Name nvarchar(512),  
@Description nvarchar(max),  
@MultiLanguageStr nvarchar(max),
@MultiLanguageJsonStr nvarchar(max),
@ExternalUrl nvarchar(512),  
@FlashCardUrl nvarchar(512),  
@DisplayOrder decimal(18,2),  
@IsActive bit,  
@CreatedBy int,  
@CreatedDate datetime,  
@UpdatedBy int,  
@UpdatedDate datetime  
)  
  
as  
  
Begin  
Declare @AreaId int

Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping where LongTermGoalId = @LongTermGoalId

Insert into ShortTermGoal(LongTermGoalId,Name,Description,MultiLanguageStr,MultiLanguageJsonStr,ExternalUrl,FlashCardUrl,AreaId,  
DisplayOrder,IsActive,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)  
Values(@LongTermGoalId,@Name,@Description,@MultiLanguageStr,@MultiLanguageJsonStr,@ExternalUrl,@FlashCardUrl,@AreaId,  
@DisplayOrder,1,@CreatedBy,GETDATE(),@CreatedBy,GETDATE(),0)  
  
Select SCOPE_IDENTITY()  
End
GO


IF object_ID(N'[dbo].[sp_InsertLongTermGoal_Map]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertLongTermGoal_Map]
GO
CREATE Procedure [dbo].[sp_InsertLongTermGoal_Map]  
(  
 @Id int,  
 @Name nvarchar(512),  
 @MultilanguageJsonStr nvarchar(max),
 @DisplayOrder decimal(18,2),  
 @IsActive bit,  
 @CreatedBy int,   
 @CreatedDate datetime,  
 @UpdatedBy int,  
 @UpdatedDate datetime,
 @AreaIds nvarchar(512)  
)  
as  
BEGIN  
Declare @LongTermId int  
  Insert into LongTermGoal  
  (  
  Name,   
  MultilanguageJsonStr,
  DisplayOrder,  
  IsActive,  
  CreatedBy,  
  CreatedDate,  
  UpdatedBy,  
  UpdatedDate,  
  IsDeleted    
  )  
  values  
  (  
   @Name,
   @MultilanguageJsonStr,
   @DisplayOrder,  
   1,  
   @CreatedBy,     
   getdate(),  
   @CreatedBy,  
   getdate(),  
   0  
  )  
  
  Select @LongTermId = SCOPE_IDENTITY()  
  SELECT value into #temp1 FROM STRING_SPLIT(@AreaIds, ',');  
  
  Insert Into LongtermGoal_Area_Mapping(LongTermGoalId,AreaId,DisplayOrder,CreatedBy,CreatedDate,UpdatedBy,UpdatedDate,IsDeleted)  
  Select   
  @LongTermId,  
  value,  
  @DisplayOrder,  
  @CreatedBy,  
  GETDATE(),  
  @CreatedBy,  
  GETDATE(),  
  0  
  From #temp1  
  SELECT @LongTermId;  
END
GO


IF object_ID(N'[dbo].[sp_InsertGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertGoalTasks]
GO
CREATE Procedure [dbo].[sp_InsertGoalTasks]  
(  
@Id int,  
@ShortTermGoalId int,  
@Name nvarchar(512),  
@Description nvarchar(max),  
@MultiLanguageStr nvarchar(max),  
@MultilanguageJsonStr nvarchar(max),  
@DisplayOrder decimal(18,2), 
@NiepidClassId int,  
@CreatedBy int,  
@IsActive bit,  
@CreatedDate datetime,  
@UpdatedBy int,  
@UpdatedDate datetime  
)  
AS  
BEGIN  
Declare @LongTermId int, @AreaId int
Select Top 1 @LongTermId = LongTermGoalId from  ShortTermGoal Where Id = @ShortTermGoalId
Select Top 1 @AreaId = AreaId from LongTermGoal_Area_Mapping Where LongTermGoalId = @LongTermId

    Insert Into GoalTask (   
 Name,  
 Description,  
 MultiLanguageStr,  
 MultiLanguageJsonStr,  
 DisplayOrder,  
 IsActive,  
 CreatedBy,  
 CreatedDate,  
 UpdatedBy,  
 UpdatedDate,  
 IsDeleted,  
 LongTermGoalId,  
 ShortTermGoalId,
 AreaId,
 NiepidClassId
 )  
 values  
 (  
 @Name,  
 @Description,  
 @MultiLanguageStr,  
 @MultilanguageJsonStr,  
 @DisplayOrder,  
 1,  
 @CreatedBy,  
 Getdate(),  
 @CreatedBy,  
 GetDate(),  
 0,  
 @LongTermId,
 @ShortTermGoalId,
 @AreaId,
 @NiepidClassId
 )
 Select SCOPE_IDENTITY()  
  
END
GO


IF object_ID(N'[dbo].[sp_InsertArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_InsertArea]
GO
CREATE Procedure [dbo].[sp_InsertArea]
(
	@Id int,
	@Name nvarchar(512),
	@MultilanguageJsonStr nvarchar(max),
	@DisplayOrder decimal(18,2),
	@IsActive bit,
	@CreatedBy int,
	@CreatedDate datetime,
	@UpdatedBy int,
	@UpdatedDate datetime
)
as
BEGIN
	Declare @AreaId int
	 Insert into Area
	 (
		  Name
		  ,DisplayOrder
		  ,MultilanguageJsonStr
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
	 )
	 values
	 (
			@Name,
			@DisplayOrder,
			@MultilanguageJsonStr,
			1,
			@CreatedBy,
			GETDATE(),
			@UpdatedBy,
			GETDATE(),
			0
	 )

	 SELECT SCOPE_IDENTITY()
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


IF object_ID(N'[dbo].[sp_GetShortTermGoalWithLongTerms]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalWithLongTerms]
GO

CREATE Procedure [dbo].[sp_GetShortTermGoalWithLongTerms]
AS
BEGIN
    SELECT 
	s.Id,
	s.Name,
	s.Description,
	s.MultiLanguageStr,
	s.MultilanguageJsonStr,
	s.DisplayOrder,
	s.IsActive,
	s.CreatedBy,
	s.CreatedDate,
	s.UpdatedBy,
	s.UpdatedDate,
	s.IsDeleted,
	l.Id LongTermGoalId,
	l.Name as LongTermGoalName,
	a.Id as AreaId,
	a.Name as AreaName

    FROM 
        ShortTermGoal s
		Left Join LongTermGoal l on s.LongTermGoalId = l.Id
		Left Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Left Join Area a on la.AreaId = a.Id
		Where s.IsActive = 1 and s.IsActive = 1 and s.IsDeleted = 0 and 
		l.IsDeleted = 0 and a.IsDeleted = 0 and a.IsActive = 1
order by s.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoalById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoalById]
GO

CREATE Procedure [dbo].[sp_GetShortTermGoalById]
(
    @Id int
)
AS
BEGIN
    SELECT 
	Id,
	Name,
	Description,
	LongTermGoalId,
	AreaId,
	MultiLanguageStr,
	MultilanguageJsonStr,
	ExternalUrl,
	FlashCardUrl,
	DisplayOrder,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted
    FROM 
        ShortTermGoal
	WHERE Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoal_POC]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoal_POC]
GO

CREATE Procedure [dbo].[sp_GetShortTermGoal_POC]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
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
	sg.*,lg.Name as LongTermGoalName,
	sg.Name_Hi,
	sg.Name_Mr

    FROM 
    ShortTermGoal sg
	join LongTermGoal lg on
	sg.LongTermGoalId =lg.Id
	Where IsNull(sg.IsDeleted, 0) = 0   And 
	      IsNull(sg.IsActive, 1) = @Status And
		 ( @Filter is null or Lower(sg.Name) Like '%'+lower(@Filter)+'%'
		  or  Lower(lg.Name) Like '%'+lower(@Filter)+'%')
		
		ORDER BY
     	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN sg.Id END,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN sg.Id END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN sg.DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN sg.DisplayOrder END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN sg.Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN sg.Name END desc,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'asc' THEN lg.Name END,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'desc' THEN lg.Name END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_GetShortTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetShortTermGoal]
GO

CREATE Procedure [dbo].[sp_GetShortTermGoal]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@IsAutoSearch  bit = false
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
	sg.*,lg.Name as LongTermGoalName, lg.MultilanguageJsonStr as LongTermGoalMultilanguageJsonStr

    FROM 
    ShortTermGoal sg
	join LongTermGoal lg on
	sg.LongTermGoalId =lg.Id
	Where IsNull(sg.IsDeleted, 0) = 0   And 
	      IsNull(sg.IsActive, 1) = @Status 
		   AND (
            @Filter IS NULL 
            OR (LOWER(sg.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 0)
            OR (LOWER(lg.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 0)
			 OR (LOWER(sg.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 1)
        )

	
		
		ORDER BY
     	CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN sg.Id END,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN sg.Id END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN sg.DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN sg.DisplayOrder END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN sg.Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN sg.Name END desc,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'asc' THEN lg.Name END,
		CASE WHEN @SortBy = 'LongTermGoal' and @SortDirection = 'desc' THEN lg.Name END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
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


IF object_ID(N'[dbo].[sp_GetLongTermGoalWithAreasById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalWithAreasById]
GO

CREATE Procedure [dbo].[sp_GetLongTermGoalWithAreasById]
(
@Id int
)
AS
BEGIN
    SELECT 
	l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.MultilanguageJsonStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted,
	a.Name as AreaName,
	a.Id as AreaId,
	 (SELECT STRING_AGG(AreaId, ', ') AS AreaIds
FROM LongTermGoal_Area_Mapping Where LongTermGoalId = @Id) AreaIds
    FROM 
        LongTermGoal l
		Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Join Area a on la.AreaId = a.Id
		Where l.Id = @Id
END
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalWithAreas]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalWithAreas]
GO
--exec sp_GetLongTermGoalWithAreas
CREATE Procedure [dbo].[sp_GetLongTermGoalWithAreas]

AS
BEGIN
    SELECT Distinct
	l.Id,
	l.Name,
	l.Description,
	l.MultiLanguageStr,
	l.MultilanguageJsonStr,
	l.DisplayOrder,
	l.IsActive,
	l.CreatedBy,
	l.CreatedDate,
	l.UpdatedBy,
	l.UpdatedDate,
	l.IsDeleted,
	a.Name as AreaName,
	a.Id as AreaId
	 --(SELECT STRING_AGG(AreaId, ', ') AS AreaIds
--FROM LongTermGoal_Area_Mapping Where LongTermGoalId = l.Id) AreaIds
    FROM 
        LongTermGoal l
		Left Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		Left Join Area a on la.AreaId = a.Id 
		Where a.IsActive = 1 and l.IsActive = 1 and a.IsDeleted = 0 and l.IsDeleted = 0

		order by l.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoalById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoalById]
GO
-- exec sp_GetLongTermGoalById 26
CREATE Procedure [dbo].[sp_GetLongTermGoalById]  
(  
    @Id int  
)  
AS  
BEGIN  
    SELECT   
 l.Id,  
 l.Name,  
 l.Description,  
 l.MultilanguageJsonStr,  
 l.DisplayOrder,  
 l.IsActive,  
 l.CreatedBy,  
 l.CreatedDate,  
 l.UpdatedBy,  
 l.UpdatedDate,  
 l.IsDeleted,
 --la.AreaId
  (SELECT STRING_AGG(AreaId, ', ') AS AreaIds
FROM LongTermGoal_Area_Mapping Where LongTermGoalId = @Id) AreaIds

-- string_agg(la.AreaId,',') as AreaIds  
    FROM   
        LongTermGoal l  
      -- Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId  
    WHERE   
        l.Id = @Id  
 --GROUP BY l.Id,  
 --l.Name,  
 --l.Description,  
 --l.MultiLanguageStr,  
 --l.DisplayOrder,  
 --l.IsActive,  
 --l.CreatedBy,  
 --l.CreatedDate,  
 --l.UpdatedBy,  
 --l.UpdatedDate,  
 --l.IsDeleted;  
END
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoal_POC]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoal_POC]
GO
-- exec [sp_GetLongTermGoal] null,1,25,'Id','desc',true
CREATE Procedure [dbo].[sp_GetLongTermGoal_POC]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
	if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' + @Filter + '%'
End
print @condition
    SELECT COUNT(*) OVER() AS TotalRecords,
	Id,
	Name,
	Description,
	MultiLanguageStr,
	DisplayOrder,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted,
	Name_Hi,
	Name_Mr
    FROM 
        LongTermGoal
	Where IsNull(IsDeleted, 0) = 0   And 
	      IsNull(IsActive, 1) = @Status And
		   ( @Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%')
		 -- (@condition like '%%' or Name like @condition)
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN DisplayOrder END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN DisplayOrder END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
END
GO


IF object_ID(N'[dbo].[sp_GetLongTermGoal]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetLongTermGoal]
GO
-- exec [sp_GetLongTermGoal] null,1,25,'Id','desc',true
CREATE Procedure [dbo].[sp_GetLongTermGoal]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END
	if(@Filter is null)
Begin
Set @condition = '%%'
End
else
Begin
Set @condition = '%' + Trim(@Filter) + '%'
End
print @condition
    SELECT COUNT(*) OVER() AS TotalRecords,
	Id,
	Name,
	Description,
	MultilanguageJsonStr,
	DisplayOrder,
	IsActive,
	CreatedBy,
	CreatedDate,
	UpdatedBy,
	UpdatedDate,
	IsDeleted
    FROM 
        LongTermGoal
	Where IsNull(IsDeleted, 0) = 0   And 
	      IsNull(IsActive, 1) = @Status And
		 (@condition = '%%' OR Name LIKE @condition)
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN DisplayOrder END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN DisplayOrder END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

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


IF object_ID(N'[dbo].[sp_GetGoalTasksWithSTGLTG_NAN]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasksWithSTGLTG_NAN]
GO

Create PROCEDURE [dbo].[sp_GetGoalTasksWithSTGLTG_NAN] 
(
	@Language NVARCHAR(100) = 'English'
)
AS
BEGIN
	SET NOCOUNT ON;

	IF OBJECT_ID('tempdb..#LongTermGoalLang') IS NOT NULL
		DROP TABLE #LongTermGoalLang

	IF OBJECT_ID('tempdb..#AreaLang') IS NOT NULL
		DROP TABLE #AreaLang

	IF OBJECT_ID('tempdb..#ShortTermGoalLang') IS NOT NULL
		DROP TABLE #ShortTermGoalLang

	SELECT *
	INTO tempdb..#AreaLang
	FROM (
		SELECT Id
			,AreaLang.JsonData AS AreaMultilanguageJsonStr
		FROM Area A
		OUTER APPLY (
			SELECT lang
				,langName
				,data
			FROM OPENJSON(a.MultilanguageJsonStr) WITH (
					lang NVARCHAR(50) '$.lang'
					,langName NVARCHAR(100) '$.langName'
					,data NVARCHAR(MAX) '$.data' AS JSON
					) Lang
			WHERE Lang.langName = @Language
			FOR JSON PATH
			) AS AreaLang(JsonData)
		WHERE A.IsActive = 1
			AND A.IsDeleted = 0
		) AS AreaLang

	SELECT *
	INTO tempdb..#ShortTermGoalLang
	FROM (
		SELECT Id
			,StgLang.JsonData AS ShortTermGoalMultilanguageJsonStr
		FROM ShortTermGoal stg
		OUTER APPLY (
			SELECT lang
				,langName
				,data
			FROM OPENJSON(stg.MultilanguageJsonStr) WITH (
					lang NVARCHAR(50) '$.lang'
					,langName NVARCHAR(100) '$.langName'
					,data NVARCHAR(MAX) '$.data' AS JSON
					) Lang
			WHERE Lang.langName = @Language
			FOR JSON PATH
			) AS StgLang(JsonData)
		WHERE stg.IsActive = 1
			AND stg.IsDeleted = 0
		) AS StgLang

	SELECT *
	INTO tempdb..#LongTermGoalLang
	FROM (
		SELECT Id
			,LtLang.JsonData AS LongTermGoalMultilanguageJsonStr
		FROM LongTermGoal ltg
		OUTER APPLY (
			SELECT lang
				,langName
				,data
			FROM OPENJSON(ltg.MultilanguageJsonStr) WITH (
					lang NVARCHAR(50) '$.lang'
					,langName NVARCHAR(100) '$.langName'
					,data NVARCHAR(MAX) '$.data' AS JSON
					) Lang
			WHERE Lang.langName = @Language
			FOR JSON PATH
			) AS LtLang(JsonData)
		WHERE ltg.IsActive = 1
			AND ltg.IsDeleted = 0
		) AS LtLang

	SELECT g.Id
		,g.Name
		,g.Description
		,g.MultiLanguageStr
		,g.MultilanguageJsonStr
		,g.DisplayOrder
		,g.IsActive
		,g.CreatedBy
		,g.CreatedDate
		,g.UpdatedBy
		,g.UpdatedDate
		,g.IsDeleted
		,l.Id AS LongTermGoalId
		,s.Id AS ShortTermGoalId
		,g.ShortTermGoalId AS ShortTermId
		,l.Name AS LongTermGoalName
		,stg.ShortTermGoalMultilanguageJsonStr AS ShortTermGoalMultilanguageJsonStr
		,s.Name AS ShortTermGoalName
		,ltg.LongTermGoalMultilanguageJsonStr AS LongTermGoalMultilanguageJsonStr
		,g.NiepidClassId
		,a.Id AS AreaId
		,a.Name AS AreaName
		,al.AreaMultilanguageJsonStr AS AreaMultilanguageJsonStr
	FROM GoalTask g
	INNER JOIN LongTermGoal l ON l.Id = g.LongTermGoalId
		AND l.IsDeleted = 0
		AND l.IsActive = 1
	INNER JOIN ShortTermGoal s ON s.Id = g.ShortTermGoalId
		AND s.IsDeleted = 0
		AND s.IsActive = 1
	INNER JOIN LongTermGoal_Area_Mapping la ON la.LongTermGoalId = l.Id
	INNER JOIN Area a ON la.AreaId = a.Id
		AND a.IsDeleted = 0
		AND a.IsActive = 1
	LEFT JOIN tempdb..#LongTermGoalLang ltg ON ltg.id = l.Id
	LEFT JOIN tempdb..#ShortTermGoalLang stg ON stg.id = s.Id
	LEFT JOIN tempdb..#AreaLang al ON al.id = a.Id
	WHERE g.IsDeleted = 0
		AND g.IsActive = 1
	ORDER BY g.DisplayOrder
END
GO


IF object_ID(N'[dbo].[sp_GetGoalTasksWithSTGLTG]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasksWithSTGLTG]
GO
CREATE Procedure [dbo].[sp_GetGoalTasksWithSTGLTG]

AS
BEGIN
SET NOCOUNT ON;

    SELECT 
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.MultilanguageJsonStr,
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
	--l.MultilanguageJsonStr as ShortTermGoalMultilanguageJsonStr,
	s.Name as ShortTermGoalName,
	--s.MultilanguageJsonStr as LongTermGoalMultilanguageJsonStr,
	g.NiepidClassId,
	a.Id as AreaId,
	a.Name as AreaName--,
	--a.MultilanguageJsonStr as AreaMultilanguageJsonStr

    FROM 
        GoalTask g
		inner Join LongTermGoal l on g.LongTermGoalId = l.Id
		inner Join ShortTermGoal s on g.ShortTermGoalId = s.Id
		inner Join LongTermGoal_Area_Mapping la on l.Id = la.LongTermGoalId
		inner Join Area a on la.AreaId = a.Id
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


IF object_ID(N'[dbo].[sp_GetGoalTasksById]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasksById]
GO

CREATE Procedure [dbo].[sp_GetGoalTasksById]
(
@Id int
)
AS
BEGIN
    SELECT 
	g.Id,
	g.Name,
	g.Description,
	g.MultiLanguageStr,
	g.MultilanguageJsonStr,
	g.DisplayOrder,
	g.IsActive,
	g.CreatedBy,
	g.CreatedDate,
	g.UpdatedBy,
	g.UpdatedDate,
	g.IsDeleted,
	g.LongTermGoalId as longTermGoalId,
	g.ShortTermGoalId,
	g.AreaId,
	g.NiepidClassId
    FROM 
        GoalTask g
		Where g.Id = @Id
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


IF object_ID(N'[dbo].[sp_GetGoalTasks]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetGoalTasks]
GO

CREATE Procedure [dbo].[sp_GetGoalTasks]
(
    @Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'DisplayOrder', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true,
	@IsAutoSearch  bit = false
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
	g.MultilanguageJsonStr,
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
	l.MultilanguageJsonStr as LongTermGoalMultilanguageJsonStr,
	s.Name as ShortTermGoalName,
	s.MultilanguageJsonStr as ShortTermGoalMultilanguageJsonStr


    FROM 
        GoalTask g
		Left Join LongTermGoal l on g.LongTermGoalId = l.Id
		Left Join ShortTermGoal s on g.ShortTermGoalId = s.Id
	Where IsNull(g.IsDeleted, 0) = 0   And 
	      IsNull(g.IsActive, 1) = @Status And
		  IsNull(l.IsDeleted, 0) = 0   And 
	      IsNull(l.IsActive, 1) = 1 And
		  IsNull(s.IsDeleted, 0) = 0   And 
	      IsNull(s.IsActive, 1) = 1 
		   AND (
            @Filter IS NULL 
            OR (LOWER(g.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 0)
            OR (LOWER(s.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 0)
            OR (LOWER(l.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 0)
			 OR (LOWER(g.Name) LIKE '%' + LOWER(@Filter) + '%' AND @IsAutoSearch = 1)
        )
		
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


IF object_ID(N'[dbo].[sp_GetArea_POC]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetArea_POC]
GO

--exec sp_GetArea null,null,null,null,true
Create Procedure [dbo].[sp_GetArea_POC]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + @Filter + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		  ,Name_Hi,
		  Name_Mr
		from Area Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						@Filter is null or Lower(Name) Like '%'+lower(@Filter)+'%'

		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN DisplayOrder END desc,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
GO


IF object_ID(N'[dbo].[sp_GetArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_GetArea]
GO

--exec sp_GetArea null,null,null,null,true
CREATE Procedure [dbo].[sp_GetArea]
(
	@Filter varchar(512) = null,
	@PageNumber int = 1,
	@PageSize int = 25,
	@SortBy varchar(20) = 'Id', 
	@SortDirection varchar(10) = 'desc',
	@Status bit = true
)
AS
BEGIN
SET NOCOUNT ON;
	Declare @condition varchar(1000)
		if(@Filter is null)
	BEGIN
		Set @condition = '%%'
	End
		else
	BEGIN
		Set @condition = '%' + Trim(@Filter) + '%'
End
  IF @PageNumber IS NULL
    BEGIN
        SET @PageNumber = 1
    END
    
    IF @PageSize IS NULL
    BEGIN
        SET @PageSize = 25
    END

	select COUNT(*) OVER() AS TotalRecords
	      ,Id
	      ,Name
		  ,MultilanguageJsonStr
		  ,DisplayOrder
		  ,IsActive
		  ,CreatedBy
		  ,CreatedDate
		  ,UpdatedBy
		  ,UpdatedDate
		  ,IsDeleted
		from Area Where IsNull(IsDeleted, 0) = 0   And 
	                    IsNull(IsActive, 1) = @Status And
						(@condition = '%%' OR Name LIKE @condition)
		
		ORDER BY
 		CASE WHEN @SortBy = 'Id' and @SortDirection = 'asc' THEN Id END asc,
		CASE WHEN @SortBy = 'Id' and @SortDirection = 'desc' THEN Id END desc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'asc' THEN Name END asc,
		CASE WHEN @SortBy = 'Name' and @SortDirection = 'desc' THEN Name END desc,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'asc' THEN DisplayOrder END,
		CASE WHEN @SortBy = 'DisplayOrder' and @SortDirection = 'desc' THEN DisplayOrder END desc,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'asc' THEN IsActive END,
		CASE WHEN @SortBy = 'Status' and @SortDirection = 'desc' THEN IsActive END desc,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'asc' THEN CreatedDate END,
		CASE WHEN @SortBy = 'CreatedDate' and @SortDirection = 'desc' THEN CreatedDate END desc

		OFFSET (@PageNumber-1)*@PageSize ROWS
		FETCH NEXT @PageSize ROWS ONLY
End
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


IF object_ID(N'[dbo].[sp_DeleteArea]') IS NOT NULL 
           DROP PROCEDURE [dbo].[sp_DeleteArea]
GO
Create Procedure [dbo].[sp_DeleteArea]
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

