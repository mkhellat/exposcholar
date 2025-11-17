document.addEventListener('DOMContentLoaded', function () {
    // DOM elements
    const toggleCameraBtn = document.getElementById('toggleCameraBtn')
    const switchCameraBtn = document.getElementById('switchCameraBtn')
    const captureBtn = document.getElementById('captureBtn')
    const retakeBtn = document.getElementById('retakeBtn')
    const acceptBtn = document.getElementById('acceptBtn')
    const cameraContainer = document.getElementById('cameraContainer')
    const previewContainer = document.getElementById('previewContainer')
    const cameraFeed = document.getElementById('cameraFeed')
    const photoCanvas = document.getElementById('photoCanvas')
    const fileInput = document.querySelector('input[type="file"][name="image"]')

    // Variables
    let stream = null
    let facingMode = 'environment' // Start with back camera

    // Initialize canvas context
    const canvas = photoCanvas
    const ctx = canvas.getContext('2d')

    // Function to start camera
    async function startCamera() {
        if (stream) {
            stopCamera()
        }

        try {
            stream = await navigator.mediaDevices.getUserMedia({
                video: { facingMode: facingMode },
                audio: false
            })

            cameraFeed.srcObject = stream
            cameraContainer.classList.remove('d-none')
            toggleCameraBtn.innerHTML = '<i class="bi bi-x-circle me-1"></i>Close Camera'
        } catch (err) {
            console.error('Error accessing camera:', err)
            alert('Unable to access camera. Please make sure you have granted camera permissions or try using a different browser.')
        }
    }

    // Function to stop camera
    function stopCamera() {
        if (stream) {
            stream.getTracks().forEach((track) => track.stop())
            stream = null
            cameraFeed.srcObject = null
            cameraContainer.classList.add('d-none')
            toggleCameraBtn.innerHTML = '<i class="bi bi-camera-fill me-1"></i>Open Camera'
        }
    }

    // Function to capture photo
    async function capturePhoto() {
        if (!stream) return

        // Set canvas dimensions to match video
        const videoWidth = cameraFeed.videoWidth
        const videoHeight = cameraFeed.videoHeight

        // Use video dimensions for consistent photos
        canvas.width = videoWidth
        canvas.height = videoHeight

        // Draw video frame to canvas
        ctx.drawImage(cameraFeed, 0, 0, canvas.width, canvas.height)

        // Convert to file and set to input immediately
        const file = await canvasToFile()
        setImageFile(file)

        // Show preview, hide camera
        cameraContainer.classList.add('d-none')
        previewContainer.classList.remove('d-none')

        // Update UI to show success
        showPhotoAddedSuccess()

        // Stop the camera
        stopCamera()
    }

    // Function to convert canvas to File object
    function canvasToFile() {
        return new Promise((resolve) => {
            canvas.toBlob(
                (blob) => {
                    const fileName = `item_photo_${Date.now()}.jpg`
                    const file = new File([blob], fileName, { type: 'image/jpeg' })
                    resolve(file)
                },
                'image/jpeg',
                0.9
            ) // 90% quality JPEG
        })
    }

    // Function to set image file to input
    function setImageFile(file) {
        const dataTransfer = new DataTransfer()
        dataTransfer.items.add(file)
        fileInput.files = dataTransfer.files
    }

    // Function to show success UI
    function showPhotoAddedSuccess() {
        toggleCameraBtn.innerHTML = '<i class="bi bi-check-circle me-1"></i>Photo Added'
        toggleCameraBtn.classList.remove('btn-outline-primary')
        toggleCameraBtn.classList.add('btn-success')
    }

    // Event: Toggle camera
    toggleCameraBtn.addEventListener('click', function () {
        if (cameraContainer.classList.contains('d-none')) {
            startCamera()
            previewContainer.classList.add('d-none')
            toggleCameraBtn.classList.remove('btn-success')
            toggleCameraBtn.classList.add('btn-outline-primary')
        } else {
            stopCamera()
        }
    })

    // Event: Switch camera
    switchCameraBtn.addEventListener('click', function () {
        facingMode = facingMode === 'environment' ? 'user' : 'environment'
        startCamera()
    })

    // Event: Capture photo
    captureBtn.addEventListener('click', capturePhoto)

    // Event: Retake photo
    retakeBtn.addEventListener('click', function () {
        previewContainer.classList.add('d-none')
        startCamera()
    })

    // Event: Accept photo (now just for visual confirmation)
    acceptBtn.addEventListener('click', function () {
        previewContainer.classList.add('d-none')
    })

    // Handle file input change
    fileInput.addEventListener('change', function () {
        if (fileInput.files && fileInput.files[0]) {
            showPhotoAddedSuccess()
            stopCamera()
            previewContainer.classList.add('d-none')
        }
    })

    // Cleanup on page unload
    window.addEventListener('beforeunload', stopCamera)
})
